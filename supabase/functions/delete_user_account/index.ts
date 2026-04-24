// import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
// import { corsHeaders } from '../_shared/cors.ts';

// Deno.serve(async (req) => {
//   if (req.method === 'OPTIONS') {
//     return new Response('ok', { headers: corsHeaders });
//   }

//   try {
//     const authHeader = req.headers.get('Authorization');
//     if (!authHeader) {
//       return new Response(
//         JSON.stringify({ error: 'Missing Authorization header' }),
//         {
//           status: 401,
//           headers: { ...corsHeaders, 'Content-Type': 'application/json' },
//         },
//       );
//     }

//     const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
//     const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
//     const admin = createClient(supabaseUrl, serviceRoleKey);

//     const jwt = authHeader.replace('Bearer ', '');
//     const {
//       data: { user },
//       error: userError,
//     } = await admin.auth.getUser(jwt);

//     if (userError || !user) {
//       return new Response(JSON.stringify({ error: 'Unauthorized' }), {
//         status: 401,
//         headers: { ...corsHeaders, 'Content-Type': 'application/json' },
//       });
//     }

//     // Optional: delete additional rows/files tied to user.id before auth delete.
//     // Example:
//     // await admin.from('tasks').delete().eq('user_id', user.id);

//     const { error: deleteError } = await admin.auth.admin.deleteUser(user.id);
//     if (deleteError) {
//       return new Response(JSON.stringify({ error: deleteError.message }), {
//         status: 400,
//         headers: { ...corsHeaders, 'Content-Type': 'application/json' },
//       });
//     }

//     return new Response(JSON.stringify({ success: true }), {
//       status: 200,
//       headers: { ...corsHeaders, 'Content-Type': 'application/json' },
//     });
//   } catch (error) {
//     const message = error instanceof Error ? error.message : 'Unknown error';
//     return new Response(JSON.stringify({ error: message }), {
//       status: 500,
//       headers: { ...corsHeaders, 'Content-Type': 'application/json' },
//     });
//   }
// });
