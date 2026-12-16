# Серверный лимит переводов люменов

Таблица public.lm_wallet_limits, строка id=1. transfer_limit — обычные переводы; owner_transfer_limit — действующий отдельный лимит владельца. Изменять только из админского SQL Editor/Table Editor. 0 отключает соответствующие переводы. Обычным клиентам доступ к таблице закрыт. RPC lm_wallet_me возвращает transfer_limit (эффективный), transfer_without_debit, tip_limit. RPC lm_wallet_send проверяет актуальное значение на каждый запрос. Реакции люменами (lm_wallet_tip) не менялись.

Пример: UPDATE public.lm_wallet_limits SET transfer_limit=100000 WHERE id=1;
