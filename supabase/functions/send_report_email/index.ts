console.log("➡️ Function loaded: send_report_email");

// Use environment variable for API key (set in Supabase Dashboard)
const SENDGRID_API_KEY = Deno.env.get("SENDGRID_API_KEY") || "";

export default async function handler(req: any) {
  console.log("📥 Incoming request to send_report_email");

  if (!SENDGRID_API_KEY) {
    console.error("❌ SendGrid API key is missing!");
    return new Response(
      JSON.stringify({ success: false, error: "SendGrid API key missing" }),
      { headers: { "Content-Type": "application/json" }, status: 500 }
    );
  }

  try {
    let bodyJson;
    try {
      bodyJson = await req.json();
      console.log("📝 Parsed JSON body:", bodyJson);
    } catch (err) {
      console.error("❌ Failed to parse JSON:", err);
      return new Response(
        JSON.stringify({ success: false, error: "Invalid JSON" }),
        { headers: { "Content-Type": "application/json" }, status: 400 }
      );
    }

    const { email, newStatus, reportDescription } = bodyJson;

    if (!email || !newStatus) {
      console.error("❌ Missing required fields");
      return new Response(
        JSON.stringify({ success: false, error: "Missing email or status" }),
        { headers: { "Content-Type": "application/json" }, status: 400 }
      );
    }

    const sgBody = {
      personalizations: [{ to: [{ email }] }],
      from: { email: "elatrshnaghm@gmail.com", name: "Your App Name" }, // חייב להיות מאומת ב-SendGrid
      subject: `Report Status Updated: ${newStatus}`,
      content: [
        {
          type: "text/html",
          value: `
            <h3>Your report has been updated</h3>
            <p>Status: ${newStatus}</p>
            <p>Description: ${reportDescription || "No description"}</p>
          `,
        },
      ],
    };

    console.log("📦 Sending request to SendGrid...");
    const resp = await fetch("https://api.sendgrid.com/v3/mail/send", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${SENDGRID_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(sgBody),
    });

    const respText = await resp.text();

    if (resp.ok) {
      console.log("✅ Email sent successfully!");
      console.log("📨 SendGrid response:", respText);
      return new Response(JSON.stringify({ success: true }), {
        headers: { "Content-Type": "application/json" },
      });
    } else {
      console.error("❌ SendGrid failed:", resp.status, respText);
      return new Response(
        JSON.stringify({ success: false, error: `SendGrid error: ${respText}` }),
        { headers: { "Content-Type": "application/json" }, status: resp.status }
      );
    }

  } catch (error) {
    console.error("🔥 Function crashed:", error);
    return new Response(
      JSON.stringify({ success: false, error: String(error) }),
      { headers: { "Content-Type": "application/json" }, status: 500 }
    );
  }
}
