import { createClient } from '@supabase/supabase-js'

const supabase = createClient(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_ANON_KEY,
  { auth: { persistSession: false } },
)

async function rpc(fn, args) {
  const { data, error } = await supabase.rpc(fn, args)
  if (error) throw error
  return data
}

export const getState = (token) => rpc('get_state', { p_token: token })

export const checkAnswer = (token, questionId, answer) =>
  rpc('check_answer', { p_token: token, p_question_id: questionId, p_answer: answer })

export const getReveal = (token) => rpc('get_reveal', { p_token: token })

export const castVote = (token, memberId, destinationId, periodId, wish, custom) =>
  rpc('cast_vote', {
    p_token: token,
    p_member_id: memberId,
    p_destination_id: destinationId,
    p_period_id: periodId,
    p_wish: wish ?? null,
    p_custom: custom ?? null,
  })

export const resetTest = (token) => rpc('reset_test', { p_token: token })

export const getAdmin = (adminToken) => rpc('get_admin', { p_admin_token: adminToken })
