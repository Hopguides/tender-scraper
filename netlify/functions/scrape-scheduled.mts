import type { Config } from "@netlify/functions";

// CONTRACT REF: Devon Sep 1 'AI should deliver what it has found to user daily'
export default async (req: Request) => {
  const { next_run } = await req.json();

  console.log("Daily scrape triggered. Next scheduled run:", next_run);

  // Trigger the background scrape function
  const siteUrl = Netlify.env.get("URL") || "http://localhost:8888";

  try {
    // Scrape SAM.gov
    await fetch(`${siteUrl}/api/scrape/sam-gov?limit=25`);
    console.log("SAM.gov scrape triggered");

    // Scrape Florida portals
    await fetch(`${siteUrl}/api/scrape/florida?portal=all`);
    console.log("Florida scrape triggered");

    console.log("All scrapers triggered successfully");
  } catch (err: any) {
    console.error("Scheduled scrape failed:", err.message);
  }
};

export const config: Config = {
  schedule: "0 6 * * *", // Every day at 6 AM UTC
};
