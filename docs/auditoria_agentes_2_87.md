# Auditoria dos agentes — 2.87
Data: 2026-12-25. Revisão estática; sem execução de testes.

## Perfis
Fonte: src/ai/mnote_ai_types.pas, src/ai/mnote_ai_profile.pas e src/ai/mnote_ai_router.pas.
| ID | Papel |
|---|---|
| management | Planejamento e execução de tarefas |
| triage | Classificação e extração |
| light_work | Trabalho leve |
| recovery | Recuperação |
| arbiter | Arbitragem |
| database | Banco |
| image | Imagem e visão |
| video | Filmes |
| model_3d | Modelos 3D |

A existência de perfis e clientes não comprova integração ponta a ponta. Validar cada provedor configurado. Perfis textuais incluem OpenAI, OpenRouter, Cerebras, Ollama, Gemini e Claude. Mídia possui clientes específicos. Não confundir catálogo com disponibilidade comercial atual.

## Achados estáticos
- AI-01 (P0): SplitTriage pode colocar uma linha acima do orçamento em Current quando o fragmento anterior não está vazio, sem sinalizar overflow. Testar linha longa no início, meio e fim; não perder conteúdo.
- AI-02 (P0): ValidateArbitration usa Exit dentro de try/except antes de Data.Free; objetos JSON inválidos podem não ser liberados. Usar try/finally e testar contratos inválidos repetidos.
- AI-03 (P1): ClassifyError procura substrings como token e auth antes de códigos transitórios. Testar 429 com mensagem contendo token, timeout e autenticação.
- AI-04 (P1): StepFingerprint e TaskFingerprint convertem todo texto para minúsculas. Verificar colisões semânticas em código e caminhos case-sensitive.
- AI-05 (P1): Revisar catálogo de modelos e validação de provider, sem assumir disponibilidade dos endpoints.

## Aceite
- Testes reproduzíveis por achado; regressão do roteador e ciclo de ferramentas.
- Perfis desativados e falhas de provedor tratados sem sucesso simulado.
- Limites de sessão, cancelamento, confirmação e rollback verificados.
- Atualizar manual e arquitetura com nove perfis, distinguindo implementação de validação.

Nenhuma correção de código foi aplicada nesta etapa. Prioridades propostas nesta auditoria.
