# Auditoria de requisitos e fila de evolução — MNote2 2.87

Data: 2026-12-25. Revisão estática parcial, sem novos builds ou testes. Prioridades propostas, sujeitas à aprovação. Não substitui os planos originais.

## Rastreabilidade

| ID | Requisito | Estado | Evidência | Critério de aceite |
|---|---|---|---|---|
| RF-01 | Triagem e divisão de tarefas | Código localizado | src/services/mnote_ai_service.pas: DecideTaskSplit | Testar divisão, dependências e pedido simples |
| RF-02 | Roteamento especializado | Código localizado | ClassifySpecialtyWithMainAI, ResolveTargetRole | Selecionar perfil correto e registrar decisão |
| RF-03 | Alterações de fonte | Código localizado | src/ai/mnote_ai_actions.pas: ExecuteWriteFile, ExecuteReplaceInFile | Validar permissões, diff, conflito e rollback |
| RF-04 | Execução de tarefas | Validação pendente nesta auditoria | docs/capability_matrix.md: TestEndToEndTaskExecution | Executar sequência com dependências, falha e retomada |
| RF-05 | DER multibanco | Implementado segundo plano; validação parcial | docs/plano_diagrama_mquery.md | Validar Oracle, PostgreSQL, SQL Server, MySQL e SQLite |
| RF-06 | Modelagem visual | Evolução proposta | docs/plano_diagrama_mquery.md | Criar/editar tabelas e relações em modelo independente |
| RF-07 | Comparação modelo/banco | Evolução proposta | mesmo plano | Mostrar diferenças sem alterar banco |
| RF-08 | DDL por dialeto | Evolução proposta para modelador | mesmo plano | Gerar prévia por engine e exigir revisão antes de aplicar |
| RF-09 | SSH/SFTP | Integração documentada; teste real sem registro | docs/capability_matrix.md | Validar autenticação, transferência e terminal |
| RNF-01 | Segurança da IA | Guardas documentadas; revisão pendente | docs/arquitetura_ide_ia.md | Testar caminhos, segredos, autorização e ações privilegiadas |
| RNF-02 | Portabilidade | CI documentado; estado atual não verificado | docs/ci.md, docs/build_linux.md | Registrar build e smoke test por plataforma |
| RNF-03 | Documentação consistente | Divergência de versões | README.md, docs/manual_usuario.md, src/mnote_version.pas | Distinguir versão do aplicativo de artefatos efetivamente publicados |

## Fila proposta

- [ ] P0: revisar catálogo real de ferramentas, perfis e permissões; atualizar arquitetura.
- [ ] P0: testar agentes, dependências, cancelamento, limites, falhas e retomada.
- [ ] P0: validar segurança de escrita, confirmação e rollback.
- [ ] P1: executar fixtures do DER nos quatro servidores pendentes; registrar resultados sem credenciais.
- [ ] P1: validar SSH/SFTP e builds por plataforma.
- [ ] P1: atualizar manual, matriz e referências de instaladores após conferir artefatos.
- [ ] P2: especificar modelador visual, comparação e DDL revisável antes de implementar.

## Limitações

A versão 2.87 foi confirmada em src/mnote_version.pas. A presença de funções não comprova funcionamento. O plano DER registra 66 verificações anteriores e quatro servidores SKIP. Não foram executados testes nesta revisão. A ausência de evidência não prova ausência de implementação. Preservar planos e histórico existentes.
