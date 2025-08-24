import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// ============= SAFE CONFIG HEADER =============
const CONFIG = {
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || '',
  GEMINI_API_KEY: Deno.env.get('GEMINI_API_KEY') || ''
};

// Samo opozori, ne vrži napake
if (!CONFIG.SUPABASE_URL || !CONFIG.SUPABASE_SERVICE_ROLE_KEY) {
  console.warn('Missing Supabase credentials');
}

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type'
};
// ============= END SAFE CONFIG =============

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // Initialize Supabase client with CONFIG
    if (!CONFIG.SUPABASE_URL || !CONFIG.SUPABASE_SERVICE_ROLE_KEY) {
      throw new Error('Supabase credentials not configured')
    }
    
    const supabase = createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_SERVICE_ROLE_KEY)

    const { limit = 10 } = await req.json().catch(() => ({}))

    console.log(`🔄 Processing ${limit} tenders with raw_data...`)

    // Get tenders with raw_data that need processing
    const { data: tenders, error: fetchError } = await supabase
      .from('tenders')
      .select('id, title, raw_data, solicitation_number, source_url')
      .not('raw_data', 'is', null)
      .is('description', null)  // Only tenders without descriptions
      .eq('active', true)
      .limit(limit)

    if (fetchError) {
      throw new Error(`Failed to fetch tenders: ${fetchError.message}`)
    }

    if (!tenders || tenders.length === 0) {
      return new Response(
        JSON.stringify({
          success: true,
          message: 'No tenders with raw_data found needing processing',
          processed: 0,
          results: []
        }),
        {
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
          status: 200,
        }
      )
    }

    console.log(`📋 Found ${tenders.length} tenders to process`)

    const results = []
    let successful = 0
    let failed = 0

    // Process each tender
    for (let i = 0; i < tenders.length; i++) {
      const tender = tenders[i]
      console.log(`[${i + 1}/${tenders.length}] Processing: ${tender.title}`)

      try {
        // Extract data from raw_data
        const extractedData = extractFromRawData(tender.raw_data)
        
        if (!extractedData.description) {
          console.log(`⚠️ No description extracted from raw_data for: ${tender.title}`)
          results.push({
            tender_id: tender.id,
            title: tender.title,
            success: false,
            error: 'No description found in raw_data'
          })
          failed++
          continue
        }

        // Update tender with extracted data
        const { error: updateError } = await supabase
          .from('tenders')
          .update({
            description: extractedData.description,
            deadline: extractedData.deadline,
            location: extractedData.location,
            point_of_contact: extractedData.contact,
            office_address: extractedData.office_address,
            naics_codes: extractedData.naics_codes,
            value_estimate: extractedData.value_estimate,
            enhanced_at: new Date().toISOString()
          })
          .eq('id', tender.id)

        if (updateError) {
          console.error(`❌ Failed to update tender ${tender.id}: ${updateError.message}`)
          results.push({
            tender_id: tender.id,
            title: tender.title,
            success: false,
            error: `Database update failed: ${updateError.message}`
          })
          failed++
        } else {
          console.log(`✅ Successfully processed: ${tender.title}`)
          results.push({
            tender_id: tender.id,
            title: tender.title,
            solicitation_number: tender.solicitation_number,
            success: true,
            extracted: {
              description_length: extractedData.description?.length || 0,
              deadline: extractedData.deadline,
              location: extractedData.location,
              has_contact: !!extractedData.contact,
              has_office_address: !!extractedData.office_address,
              naics_count: extractedData.naics_codes?.length || 0
            }
          })
          successful++
        }

      } catch (error) {
        console.error(`❌ Error processing tender ${tender.id}: ${error.message}`)
        results.push({
          tender_id: tender.id,
          title: tender.title,
          success: false,
          error: error.message
        })
        failed++
      }

      // Small delay between processing
      await new Promise(resolve => setTimeout(resolve, 500))
    }

    return new Response(
      JSON.stringify({
        success: true,
        processed: tenders.length,
        successful,
        failed,
        results,
        summary: `Processed ${tenders.length} tenders: ${successful} successful, ${failed} failed`
      }),
      {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 200,
      }
    )

  } catch (error) {
    console.error('Error in process-raw-tenders:', error)
    return new Response(
      JSON.stringify({
        success: false,
        error: error.message
      }),
      {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 500,
      }
    )
  }
})

function extractFromRawData(rawData: any): any {
  if (!rawData) return {}

  try {
    // Parse raw_data if it's a string
    const data = typeof rawData === 'string' ? JSON.parse(rawData) : rawData
    
    const extracted = {
      description: null,
      deadline: null,
      location: null,
      contact: null,
      office_address: null,
      naics_codes: null,
      value_estimate: null
    }

    // Extract description from various possible fields
    extracted.description = 
      data.description ||
      data.additionalInfoText ||
      data.descriptionOfRequirement ||
      data.statementOfWork ||
      data.title ||
      null

    // Clean up description
    if (extracted.description && typeof extracted.description === 'string') {
      extracted.description = extracted.description.trim()
      if (extracted.description.length < 10) {
        extracted.description = null
      } else if (extracted.description.length > 2000) {
        extracted.description = extracted.description.substring(0, 2000) + '...'
      }
    }

    // Extract deadline
    extracted.deadline = 
      data.responseDeadLine ||
      data.submissionDeadline ||
      data.deadlineDate ||
      data.dueDate ||
      null

    // Extract location
    extracted.location = 
      data.placeOfPerformance?.streetAddress ||
      data.placeOfPerformance?.city ||
      data.officeAddress?.city ||
      data.popStateCode ||
      data.popZipCode ||
      null

    // Extract contact information
    if (data.pointOfContact && Array.isArray(data.pointOfContact) && data.pointOfContact.length > 0) {
      const contact = data.pointOfContact[0]
      extracted.contact = {
        name: contact.fullName,
        email: contact.email,
        phone: contact.phone,
        title: contact.title
      }
    }

    // Extract office address
    if (data.officeAddress) {
      extracted.office_address = {
        street: data.officeAddress.streetAddress,
        city: data.officeAddress.city,
        state: data.officeAddress.state,
        zipCode: data.officeAddress.zipcode,
        country: data.officeAddress.countryCode
      }
    }

    // Extract NAICS codes
    if (data.naicsCode && Array.isArray(data.naicsCode)) {
      extracted.naics_codes = data.naicsCode.map((naics: any) => 
        typeof naics === 'object' ? naics.code : naics
      ).filter(Boolean)
    } else if (data.naicsCode && typeof data.naicsCode === 'string') {
      extracted.naics_codes = [data.naicsCode]
    }

    // Extract value estimate
    extracted.value_estimate = 
      data.awardAmount ||
      data.contractValue ||
      data.estimatedValue ||
      null

    return extracted

  } catch (error) {
    console.error('Error parsing raw_data:', error)
    return {}
  }
}

/* To test this function:
curl -X POST https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/process-raw-tenders \
  -H "Authorization: Bearer YOUR_SERVICE_KEY" \
  -H "Content-Type: application/json" \
  -d '{"limit": 10}'
*/