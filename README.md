# Infinito Online V5.0 — fundação experimental
Base: V4 original, fundo e layout preservados. Abra index.html via Live Server para testar localmente. O guia contextual aparece no editor. O modo local continua demonstrativo, sem segurança multiusuário.

## Configuração online (ambiente de teste)
1. Crie um projeto Supabase separado. Execute schema.sql no SQL Editor uma única vez.
2. Em Authentication, habilite anonymous sign-ins (configure CAPTCHA e limites antes de exposição pública). Crie o usuário mestre por e-mail/senha no painel. Copie seu UUID e execute `insert into public.masters values ('UUID_REAL');`.
3. Preencha config.js com Project URL e publishable/anon key. Nunca use service_role no navegador.
4. Abra via Live Server. Entre como mestre, crie campanha, copie link, importe JSON ou migre fichas locais. Convites individuais são exibidos em Convites das fichas. Jogador entra anonimamente, ingressa na campanha e resgata convite individual ou cria ficha. A identidade anônima depende do navegador; recuperação entre dispositivos ainda não implementada.
5. Teste com dois perfis de navegador antes de publicar. Verifique que jogador não consegue ler/editar fichas alheias nem alterar classe/patamar por API. Não use dados reais antes da homologação.

## Limitações
Sem teste de integração Supabase ou navegador nesta entrega. RLS e triggers são implementação inicial, não auditoria de segurança. Sem Realtime, QR automático, wizard completo, Codex, recuperação de conta, Storage separado ou resolução de conflitos. Tokens ficam no JSON. Salvamento online assíncrono; não feche até confirmação. Migração local pode duplicar fichas se repetida. Regras e fórmulas V4 permanecem provisórias. Para atualizar lista, reabra campanha. Convites devem ser tratados como segredos. Não publique a configuração local como ambiente seguro.
