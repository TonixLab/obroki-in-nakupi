// Vercel build: iz okoljskih spremenljivk zapiše public/config.js
const fs=require('fs');
const u=process.env.SUPABASE_URL,k=process.env.SUPABASE_ANON_KEY;
if(u&&k){fs.writeFileSync('public/config.js','window.APP_CONFIG='+JSON.stringify({SUPABASE_URL:u,SUPABASE_ANON_KEY:k})+';\n');console.log('config.js ustvarjen iz okoljskih spremenljivk')}
else console.log('SUPABASE_URL/SUPABASE_ANON_KEY nista nastavljena, ostane public/config.js');
