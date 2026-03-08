import { useState } from 'react'

export default function Profile() {
  const [company, setCompany] = useState({
    name: 'Clean Sweep Hydroblasting',
    industry: 'Industrial Services',
    size: 'small',
    website: 'https://cleansweephydro.com',
    email: 'bids@cleansweephydro.com',
    phone: '(561) 555-0142',
    duns_number: '078456123',
    cage_code: 'ABC12',
  })

  const [capabilities] = useState([
    { name: 'Hydroblasting', naics: '238320', type: 'service', level: 'expert' },
    { name: 'Surface Preparation', naics: '238320', type: 'service', level: 'expert' },
    { name: 'Industrial Coating Removal', naics: '238320', type: 'service', level: 'expert' },
    { name: 'Marine Hull Cleaning', naics: '488390', type: 'service', level: 'certified' },
    { name: 'Concrete Repair', naics: '237310', type: 'service', level: 'intermediate' },
    { name: 'Lead Paint Abatement', naics: '562910', type: 'certification', level: 'certified' },
  ])

  const [certifications] = useState([
    'Small Business Enterprise (SBE)',
    'SSPC QP1 Certified',
    'OSHA 40-Hour HAZWOPER',
    'Florida Contractor License #CBC123456',
  ])

  return (
    <div className="p-6 max-w-4xl">
      <h1 className="text-2xl font-semibold mb-6">Company Profile</h1>

      {/* Company Info */}
      <div className="bg-gray-900 border border-gray-800 rounded-lg p-6 mb-6">
        <h2 className="text-lg font-medium mb-4">Company Information</h2>
        <div className="grid grid-cols-2 gap-4">
          {Object.entries(company).map(([key, val]) => (
            <div key={key}>
              <label className="text-xs text-gray-500 uppercase">{key.replace(/_/g, ' ')}</label>
              <input
                type="text"
                value={val}
                onChange={(e) => setCompany({ ...company, [key]: e.target.value })}
                className="w-full mt-1 bg-gray-800 border border-gray-700 rounded px-3 py-2 text-sm text-gray-200"
              />
            </div>
          ))}
        </div>
      </div>

      {/* Capabilities */}
      <div className="bg-gray-900 border border-gray-800 rounded-lg p-6 mb-6">
        <h2 className="text-lg font-medium mb-4">Capabilities & NAICS Codes</h2>
        <div className="space-y-3">
          {capabilities.map((cap, i) => (
            <div key={i} className="flex items-center justify-between bg-gray-800 rounded-lg px-4 py-3">
              <div>
                <span className="text-sm text-gray-200">{cap.name}</span>
                <span className="text-xs text-gray-500 ml-3">NAICS {cap.naics}</span>
              </div>
              <div className="flex items-center gap-2">
                <span className="text-xs px-2 py-0.5 rounded bg-gray-700 text-gray-400">{cap.type}</span>
                <span className={`text-xs px-2 py-0.5 rounded ${
                  cap.level === 'expert' ? 'bg-green-900/40 text-green-300' :
                  cap.level === 'certified' ? 'bg-blue-900/40 text-blue-300' :
                  'bg-gray-700 text-gray-400'
                }`}>{cap.level}</span>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* Certifications */}
      <div className="bg-gray-900 border border-gray-800 rounded-lg p-6">
        <h2 className="text-lg font-medium mb-4">Certifications</h2>
        <div className="flex flex-wrap gap-2">
          {certifications.map((cert, i) => (
            <span key={i} className="text-sm px-3 py-1.5 rounded-lg bg-gray-800 border border-gray-700 text-gray-300">{cert}</span>
          ))}
        </div>
      </div>
    </div>
  )
}
