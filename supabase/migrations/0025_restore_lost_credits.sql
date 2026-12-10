-- ============================================================
-- 0025 — Créditos perdidos em vagas pagas com crédito
--
-- Falha corrigida no código: quem entrava com CRÉDITO e depois desistia, era
-- removido pelo admin ou tinha o jogo cancelado não recebia nada de volta (o
-- sistema procurava um Pix pago, que não existe nesse caso). O crédito ficava
-- "usado" num jogo do qual a pessoa saiu.
--
-- 1. Devolve esses créditos (volta a "disponível").
-- 2. Gabriel Gomes: pagou o jogo de 26/11 duas vezes (crédito + Pix). O Pix
--    vira um crédito novo de R$ 15. Idempotente.
-- ============================================================

-- 1) créditos usados em jogos dos quais o jogador saiu, sem Pix pago nesse jogo
update credits c
   set status = 'available', used_game_id = null, used_at = null, updated_at = now()
  from game_participants gp
 where c.status = 'used'
   and c.used_game_id is not null
   and gp.game_id = c.used_game_id
   and gp.player_id = c.player_id
   and gp.status in ('withdrawn', 'removed', 'pending_review')
   and not exists (
     select 1 from charges ch
      where ch.game_id = c.used_game_id and ch.player_id = c.player_id
        and ch.type = 'dropin' and ch.status in ('received', 'confirmed'));

-- 2) Gabriel Gomes: Pix do jogo de 26/11 pago em dobro vira crédito
insert into credits (player_id, team_id, amount, origin_charge_id, reason, refundable)
select ch.player_id, ch.team_id, ch.amount, ch.id,
       'Pagou o jogo de 26/11/2026 em dobro (crédito + Pix) — devolvido como crédito', true
  from charges ch
 where ch.asaas_payment_id = 'pay_v1xtbwa34byzeilp'
   and ch.status in ('received', 'confirmed')
   and not exists (select 1 from credits x where x.origin_charge_id = ch.id and x.status <> 'revoked');
