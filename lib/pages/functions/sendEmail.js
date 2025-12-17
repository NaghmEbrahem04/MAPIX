import nodemailer from "nodemailer";

async function sendEmail(toEmail, subject, body) {
  try {
    const transporter = nodemailer.createTransport({
      host: "smtp.gmail.com",
      port: 587,
      secure: false, // TLS
      auth: {
        user: "elatrshnaghm@gmail.com",
        pass: "hvijippszipohpna", // App Password ONLY
      },
    });

    const mailOptions = {
      from: '"Your App Name" <elatrshnaghm@gmail.com>',
      to: toEmail,
      subject: subject,
      html: body, // תומך ב-HTML
    };

    const info = await transporter.sendMail(mailOptions);

    console.log("Email sent:", info.messageId);
  } catch (error) {
    console.error("Error sending email:", error.message);
  }
}

// דוגמה לשימוש:
sendEmail("test@example.com", "Hello!", "<h1>Test email</h1>");
