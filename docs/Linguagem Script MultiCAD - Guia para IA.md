# Linguagem Script MultiCAD — Guia de implementação e operação para IA

**Contrato proposto de API 1.0 · 28/12/2026 · MultiCAD / MultiSuite**

Este documento é destinado à IA que implementará a linguagem, à IA que gera scripts e à IA que revisa as entregas. Complementa o manual **Linguagem Script MultiCAD.md**. A API atual existe em `multicad/src/features/multicad_modelscript.pas`; o aumento de cobertura, as sobrecargas, o editor, a injeção em documento existente e os auxiliares são requisitos novos, não funcionalidades homologadas.

## 1. Escopo e coordenação

- Trabalhe no ramo `fila`, respeitando `AGENTS.md` e as tarefas CAD0–CAD6. Não altere o MultiCAD simultaneamente com outro agente sem a liberação/coordenação prevista no arquivo. Preserve os arquivos locais não rastreados da CAD3 (`iso286.json`, `multicad_tol.pas`, testes de tolerância).
- Não altere a biblioteca CHATGPT, outros aplicativos, o instalador, binários ou workflows fora das permissões concedidas. Esta especificação não autoriza commit/push ou a mudança da fila por conta própria.
- Reaproveite as classes, funções de validação, solver, reconstrução, persistência `.mcad` v1 e operações de undo existentes. Não implemente um segundo núcleo geométrico nem simule cliques na UI.
- A fonte de verdade da assinatura completa é a classe da operação mais seu código de leitura do PropertyManager. Se a interface não expõe um campo persistido, mapear esse campo no script só quando o núcleo efetivamente o aplica. Diferencie `suportado`, `indisponível no núcleo atual` e `a implementar`.
- Preserve todos os 27 comandos e nomes existentes. Não guarde parâmetros desconhecidos como se tivessem sido aplicados. O contrato suporta até 3 assinaturas por nome, inclusive legadas, uma delas completa. Não confundir o script de modelagem com o script de articulações (`multicad_rigscript.pas`). Integração futura com MultiProject usa as operações tipadas da CAD6; não executar scripts livres vindos da IA sem as permissões da tarefa.

## 2. Evidência examinada

| Fonte | O que comprova |
|---|---|
| `multicad_modelscript.pas` | `COMMANDS[0..26]`; `TCadModelAPI`, `CadRunModelScript`, `Build`, `OpenSketch`, `MakeSolid`, validação e execução Pascal Script. |
| `multicad_propman.pas` | `Build/ReadExtrude` (linhas 784–944); `Build/ReadRevolve` (945–1008); `Build/ReadSweep` (1009–1065); `Build/ReadThread` (1066–1136); `Build/ReadGear` (1137–1230); `Build/ReadPlane` (1284–1342); `Build/ReadAxis` (1343+); `Build/ReadDraft`, `Rib`, `Loft`, `Hole`, `Pattern` (1390–1699). |
| `multicad_main.pas` | `StartSketch`, `ExitSketch`, handlers de operações; `PMOK` valida, reconstrói, atualiza a vista, confirma edição; `PMCancel` cancela. A interface atual não referencia diretamente `multicad_modelscript` no `uses` da janela. |
| `multicad_document.pas` | `TCadDocument.NewPart`, `AddFeature`, `AddSketch`, `AddPlane`, `AddExtrude`, `AddRevolve`, `FindById`, `Eval`, `SolveSketch`, `ValidateAll`, `ToJSON/LoadFromJSON` e IDs persistentes. |
| `multicad_sketch.pas` | Entidades e restrições, IDs, referências e métodos de desenho; pontos de esboço locais, raio de círculo no núcleo. |
| `multicad_extrude.pas`, `multicad_refgeom.pas`, demais features | Campos persistidos, enum codes, validate/dependencies e defaults que fundamentam o catálogo completo. |
| Capturas `13_extrusao_painel.png`, `17_plano_painel.png`, `14_furo_painel.png` de `imgs/manual_multicad_0_0_8_4` | Painéis visualmente examinados: seção De/Direção 1/2, tipo/referências/valores de plano, tipo/especificação/condição final de furo. São históricas; o código atual confirma o mapeamento. |
| `test_model_script.lpr` / [CI Windows 28/12](https://github.com/marcelomaurin/multicnc/actions/runs/52277469989/job/161669166860) | 17 conferências aprovadas, 3 falhas (volume de placa e roscas de porca/parafuso), núcleo Pascal sem OCCT. Não afrouxar testes. |

## 3. Arquitetura requerida

```text
editor Pascal / IA geradora de código
  -> catálogo versionado de métodos, assinaturas e tipos
  -> análise de tokens e resolução de sobrecargas
  -> Pascal Script (compilador + runtime restrito)
  -> adaptador TCadModelAPI / operação tipada
  -> validação de argumentos e referências reais
  -> TCadDocument.AddFeature / classes normais + solver
  -> TCadRebuilder.Rebuild + diagnósticos + medidas
  -> documento de trabalho -> prévia -> aplicar / cancelar
  -> árvore editável / propriedades / Undo / .mcad
```

### 3.1 Unidade de catálogo (proposta)

Criar `multicad_modelscript_catalog.pas` ou adaptar o catálogo atual sem quebrar `CadScriptCommandCount/Command`. Uma única tabela fonte guarda `PublicName`, `InternalName`, `Arity`, lista tipada de parâmetros, `ReturnType`, `Since`, `Implemented`, `FeatureKind`, defaults, regras, capacidades de núcleo, ajuda e snippet. A lista do editor e a documentação/machine-readable manifest são geradas dela. Validar a inicialização: nomes ignorando maiúsculas, 1 a 3 assinaturas por nome, exatamente uma completa, nenhuma aridade repetida, internals únicos, todas registradas em compilador e runtime; nenhum comando meramente documentado aparece como disponível.

### 3.2 Implementando sobrecargas no Pascal Script

A versão local de `uPSCompiler.pas` (Lazarus/PascalScript) em `AddDelphiFunction` usa `FindProc(DOrgName)` e lança `RPS_DuplicateIdent` quando `FAllowDuplicateRegister` é False. Permitir registro duplicado **não prova** que compilador/runtime escolhem corretamente a assinatura nem que `RegisterDelphiMethod` distingue os símbolos. Antes de alterar a API, faça um teste mínimo da linguagem. O catálogo deste contrato foi desenhado para aridades distintas por nome; portanto, a resolução pode ser inequívoca sem conversões implícitas de tipo.

**Estratégia preferida:** provar overload nativo para funções externas de aridades diferentes, no compilador e runtime atuais, em Windows x64 e Linux x64. Se passar, usar essa capacidade localmente sem modificar a biblioteca global. Caso contrário, implementar resolução lexical na camada MultiCAD:

1. Tokenizar Pascal (identificadores, palavras reservadas, números, operadores, comentários `{...}`, `(*...*)`, `//`, strings com aspas duplicadas, diretivas). Preservar as linhas e posições para diagnóstico; não aplicar regex a texto bruto.
2. Reconhecer somente chamadas de nomes reservados do catálogo, ignorando strings/comentários e declarações de usuário. Contar argumentos no nível correto, inclusive chamadas aninhadas, simples ou multilinha; tratar parênteses, colchetes e listas. O zero argumento legado (ex.: `CortarTudo` e `Volume`) continua aceito. Proibir redefinir nomes reservados ou declarar variáveis que os sombreiem, com erro explícito.
3. Resolver por (nome, aridade). Se inválido, relatar as assinaturas válidas na linha original. Reescrever simbolicamente para nomes únicos de implementação como `__mc_Extrudar_1`, `__mc_Extrudar_3`, `__mc_Extrudar_2`. Não expor esses nomes como API pública, nem aceitar referência direta de código externo a eles.
4. O compilador continua responsável pela checagem dos tipos, valores e semântica Pascal. Registrar internals uma única vez e vincular seus ponteiros distintos com a convenção de chamada comprovada. Testar as três formas com valores que tenham efeitos geometricamente diferentes. Preservar mapeamento de coluna quando o identificador gerado for maior; evitar renomear dentro de código do próprio usuário.
5. Registros públicos `TExtrusao`, `TDirecaoExtrusao`, `TFuro` etc. devem ser declarados no compilador. Testar passagem/retorno de records com strings, booleanos e records aninhados pela ABI PascalScript/FPC (especialmente Win64). Se não for seguro, gerar wrappers **em Pascal Script** que convertem cada campo para parâmetros primitivos de métodos internos únicos; não passar ponteiros nem objetos do host ao script. Os inicializadores podem ser wrappers do catálogo que retornam registros tipados. Não reduzir a forma completa a JSON livre ou omitir campos por limitação de ABI sem revisão; se uma capacidade não puder ser implementada, não publicá-la como disponível.

> Critério mínimo: mesmo texto `Extrudar(10)`, `Extrudar(E,10,False)` e `Extrudar(E,Op)` compila e chama a implementação correta, e um novo método com quarta assinatura é rejeitado pelo teste do catálogo. Sequências comentadas, string `'Extrudar(10)'` e chamadas internas preservam seu conteúdo. Entradas como `Extrudar()` ou `Extrudar(1,2,3,4)` dão diagnóstico de assinatura. Evitar chamadas públicas que diferem apenas pelo tipo; todas as formas do manual têm aridades distintas.

## 4. Mapeamento normativo de registros (API → modelo visual)

Convenção: `I=Integer`, `D=Double`, `B=Boolean`, `S=string`. As listas S separam IDs/referências por `;`; resolver cada item, rejeitar ambiguidades, duplicatas indevidas, itens vazios entre separadores e referências que não existam. Não transformar listas em índices. Inicializadores `Padrao...` retornam defaults da classe real; para formas curtas, o catálogo registra overrides deliberados e explícitos, com teste de igualdade entre curto e completo.

### 4.1 Plano / eixo

| Campo da função Plano completa | Propriedade TCadPlane | Origem UI |
|---|---|---|
| Tipo | PlaneType (mapear códigos CAD_PLANE_TYPE_CODES) | tipo |
| Ref1, Ref2, Ref3 | Refs (tamanho CAD_PLANE_TYPE_REFS[Tipo]) | referências 1–3 |
| Distancia | Distance | distância |
| Angulo | Angle | ângulo |
| Inverter | Flip | inverter |
| Quantidade | Count | número de planos |

O painel exclui `ptStandard`. O script consulta plano padrão existente por `PlanoPadrao`. Não alterar `Std`, `Frame` ou `FrameValid` diretamente: são definidos/criados pelo modelo e calculados na reconstrução. `Plano` tem aridades 2, 4 e 8. O modo intermediário de 4 parâmetros só usa Valor quando faz sentido: ângulo ou distância; valor desnecessário deve ser zero. Formas que exigem Ref3 usam a completa. Verificar se `Count` gera efetivamente múltiplos referenciais; se não, rejeitar >1 até tarefa correspondente. `Eixo` aridades 1 e 3; `TCadAxis.AxisType`, `Refs` pelo enum `CAD_AXIS_TYPE_CODES`. Origem/direção/validade são saídas, não argumentos.

### 4.2 Extrusão e corte

Mapear `Extrudar(1/3/2 argumentos)`, `Cortar(1/3/2)`, `NovoCorpo(1/3/2)` e `CortarTudo(0/1/2)` a implementação comum, preservando semântica legada. `TCadExtrude` e `TCadExtrudeCut` devem ser criados pelo documento, com IDs normais, sem modificar malha diretamente. `SketchId` é o parâmetro explícito, ou esboço ativo na forma antiga.

| Registro `TExtrusao` | Campo TCadExtrude |
|---|---|
| Inicio | StartKind (CAD_START_CODES) |
| ReferenciaInicio | StartRef |
| DeslocamentoInicio | StartOffset |
| InverterInicio | StartReverse |
| Direcao1 / Direcao2 | Dir1 / Dir2 |
| UsarDirecao2 | UseDir2 |
| Fino / TipoFino | Thin / ThinType (CAD_THIN_CODES) |
| Espessura1 / Espessura2 | ThinT1 / ThinT2 |
| InverterFino | ThinReverse |
| TamparExtremidades / EspessuraTampa | CapEnds / CapThickness |
| Contornos | Contours |
| Mesclar / InverterLadoCorte | Merge / FlipSide |
| EscopoTodos / EscopoAutomatico / Corpos | ScopeAll / ScopeAuto / ScopeBodies |

| `TDirecaoExtrusao` (ambas direções) | `TCadExtrudeDir` |
|---|---|
| Condicao | EndCond (CAD_END_CODES) |
| Profundidade / Expressao | Depth / DepthExpr |
| Inverter / ReferenciaDirecao | Reverse / DirRef |
| Alvo / Deslocamento | Target / Offset |
| InverterDeslocamento / TransladarSuperficie | OffsetReverse / TranslateSurface |
| Inclinacao / InclinacaoParaFora | Draft / DraftOutward |

Incluir `PadraoExtrusao(Corte:B):TExtrusao`, com inicialização a partir de `TCadExtrude.Create` ou `TCadExtrudeCut.Create`, copiando todos os campos inclusive direção 2. Confirmar a direção do corte pela classe/reconstrução, não inferir visualmente. Validar condição `CadEndAllowed`, profundidade/target `CadEndNeedsDepth/Target`, plano médio vs segunda direção, espessuras positivas e tampas, suporte de referência de direção, contorno e escopo de corpos. O painel não expõe todos os campos do núcleo; tratar os que não funcionam como indisponíveis, com testes negativos. `NovoCorpo` exige Merge=False. `CortarTudo` exige `through_all_both`; as formas existentes atuais mesclam ou escolhem corpo segundo o contexto existente, que deve continuar estável. Rejeitar parâmetros contraditórios em vez de descartá-los.

### 4.3 Esboço e elementos

| Ação | Classe/método real | Requisitos |
|---|---|---|
| Criar esboço | Doc.AddSketch(PlaneRef,Name) | validar plano/face; lembrar ID ativo |
| Finalizar/editar | fechar sessão sem apagar feature; Doc.SolveSketch | permitir esboços independentes para loft/varredura; sem fechar perfil automaticamente |
| Linha / linha de centro | AddLine(AConstruction) / AddCenterline | coordenadas locais; centro implica construção |
| Círculo | AddCircle(X,Y,R) | converter diâmetro para raio uma vez; preservar ID |
| Retângulo | AddRectangle(X1,Y1,X2,Y2) | exato centro/medidas ou cantos; preservar relações automáticas |
| Polígono/sextavado | AddPolygon(CX,CY,R,N,AStartDeg) | sextavado usa medida entre faces, não diâmetro; legado compatível |
| Ponto, arco, ranhura | AddPoint / AddArc / AddArc3P / AddSlot | IDs verdadeiros; arco anti-horário; 3 pontos não colineares; construção apenas onde implementada |
| Restrição, fixa, simétrica | AddConstraint / AddFixed / AddSymmetric | mapear enum; terceira linha simétrica; solver; valores não inventados |
| Cota | AddDimension, SetConstraintText, SetConstraintDriving, SetConstraintTextOffset | cota dirigente/dirigida, nome/expressão, posição textual; encontrar índice pelo ID antes de editar |
| Referência projetada | AddReferencePoint, SketchReferencePoint | atualização associativa; ponto de outro esboço real, sem contaminar geometria fonte |

`UltimaEntidade` e `EntidadesCriadas` retornam IDs coletados após a ação. Não presumir `Id+1`, ainda que certas rotinas do núcleo criem IDs consecutivos. `Cota` retorna ID da restrição; `Restricao` completa aceita campos do terceiro elemento somente quando a geometria exige. Operações de esboço devem integrar solver e histórico sem reconstruir um perfil inválido a cada segmento: ao desenhar, validar entidades individualmente; ao finalizar ou consumir, validar o perfil exigido pela próxima operação. Perfis abertos são permitidos para nervura, caminhos, construção e recursos finos conforme núcleo.

**Etapa 2 de ferramentas de esboço:** expor assinaturas abaixo após confirmar o mapeamento em `multicad_sketchtools.pas`, `multicad_sketchtrim.pas`, `multicad_sketchpattern.pas`, `multicad_sketchtext.pas`, `multicad_sketchedit.pas`, e handlers `SketchOffsetClick`, `SketchMirrorClick`, `SketchConvertClick`. São propostas de API, não homologadas; não registrar comportamento não suportado.

| Nome | Assinatura completa proposta (uma por método enquanto não houver casos reduzidos validados) |
|---|---|
| ApagarEntidade | `(Esboco,Entidade:I)` |
| ApagarRestricao | `(Esboco,Restricao:I)` |
| EditarCota | `(Esboco,Cota:I; Expressao:S; Dirigente:B)` |
| Aparar | `(Esboco,Entidade:I; X,Y:D)` — ponto que o usuário clicaria, executar a mesma ferramenta, não cortar por amostragem de malha |
| ConverterEntidades | `(Esboco:I; Referencias:S)` |
| DeslocarEntidades | `(Esboco:I; Entidades:S; Distancia:D; Inverter:B)` |
| EspelharEsboco | `(Esboco:I; Entidades:S; Linha:I)` |
| PadraoLinearEsboco | `(Esboco:I; Entidades:S; QX,QY:I; DX,DY:D)` |
| PadraoCircularEsboco | `(Esboco:I; Entidades:S; CX,CY,Angulo:D; Quantidade:I)` |
| TextoEsboco | não homologar assinatura até inventariar tipo de fonte, tamanho, alinhamento e todos os campos efetivos da caixa de diálogo; não fingir cobertura completa |

A terceira fase inventaria operações visuais adicionais: texto 3D, importação CAD, geração por IA, malhas, aparências e desenho técnico. Elas não são operações de geometria paramétrica determinística simples; devem ter contratos próprios (seleção de arquivos autorizada, configurações reais, confirmação de rede e créditos, sem scripts livres de arquivos). Não fazer importação ou exportação invisível.

### 4.4 Furo, revolução e varredura — records completos

`TFuro`: `Esboco:I -> SketchId`; `Tipo:S -> HoleType`; `Medida:S -> Size`; `Ajuste:S -> Fit`; `PassoFino:B -> FinePitch`; `Diametro:D -> Diameter`; `Condicao:S -> EndCond`; `Profundidade:D -> Depth`; `PontaBroca:B -> DrillTip`; `Inverter:B -> Reverse`; `ComprimentoRosca:D -> ThreadDepth`. Usar enums reais (`CAD_HOLE_TYPE_CODES`, `CAD_HOLE_END_CODES`, tabela de ajuste em `multicad_threads`). `Furo` aridades 2,3,1. A forma curta passante especifica somente o diâmetro; cega usa profundidade positiva. `PadraoFuro()` gera `TFuro` copiando o construtor real; `Esboco` deve ser fornecido pelo chamador. Furos roscados do assistente não equivalem à hélice.

`TRevolucao`: `Esboco:I -> SketchId`; `Eixo:S -> AxisRef`; `Condicao:S -> Cond`; `Angulo:D -> Angle`; `Inverter:B -> Reverse`; `UsarDirecao2:B -> UseDir2`; `Angulo2:D -> Angle2`; `Contornos:S -> Contours`; `Mesclar:B -> Merge`; `InverterLadoCorte:B -> FlipSide`. `Revolver/CortarRevolucao` aridades 2/3/1. `PadraoRevolucao(Corte:B)`; `Doc.AddRevolve` e `TCadRevolveCut` para corte. Não inventar condições não existentes; `blind`/`mid_plane` são as duas atuais. Sem eixo explícito, usar somente linha de centro inequívoca; conferir contorno e ângulos.

`TVarredura`: `Perfil:I -> SketchId`; `Caminho:I -> PathSketchId`; `Circular:B -> Circular`; `Diametro:D -> Diameter`; `DiametroInterno:D -> InnerDiameter`; `Contornos:S -> Contours`; `Mesclar:B -> Merge`; `InverterLadoCorte:B -> FlipSide`. `Varrer` aridades 2,3,1; `CortarVarredura` 2,1. `PadraoVarredura(Corte:B)`; perfil circular usa `Perfil=0`, caminho aberto e diâmetro válido. Formas simples usam perfil explícito. Conservar a seleção de contornos.

### 4.5 Operações restantes

| Método / classe | Mapeamento da assinatura completa |
|---|---|
| Loft / TCadLoft | Secoes→Sections (IDs em ordem); Mesclar→Merge |
| Nervura / TCadRib | Esboco→SketchId; Espessura→Thickness; Inverter→Flip |
| Inclinacao / TCadDraft | Neutral→Neutral; Faces→Faces; Angulo→Angle; Inverter→Reverse; exige ponte OCCT com capacidade draft |
| Filete / TCadFillet3D | Arestas→Edges; Raio→Radius |
| Chanfro / TCadChamfer3D | Arestas→Edges; Modo→Mode; D1→Distance; D2→Distance2; Angulo→Angle; Inverter→Flip |
| Casca / TCadShell | Faces→Faces (vazio=oco fechado); Espessura→Thickness; ParaFora→Outward |
| Redimensionar / TCadScale | Corpo→TargetBody; Modo→Mode; X/Y/Z→ScaleX/Y/Z; fatores positivos; modo proporcional impõe X=Y=Z |
| PadraoCircular / TCadCircularPattern | Sementes→Seeds; Eixo→AxisRef; Quantidade→Count; Angulo→Angle; Igual→EqualSpacing; Inverter→Reverse |
| Espelhar / TCadMirror | `TEspelho.Sementes:S→Seeds`; `Plano:S→PlaneRef`; aridades 2,1 |
| PadraoLinear / TCadLinearPattern | `TPadraoLinear.Sementes:S→Seeds`; `Direcao1/2:S→Dir1/2`; `Espacamento1/2:D→Spacing1/2`; `Quantidade1/2:I→Count1/2`; `Inverter1/2:B→Reverse1/2`; `UsarDirecao2:B→UseDir2` |

`TRosca`: `Face:S→FaceRef`, `Medida:S→Size`, `PassoFino:B→Fine`, `Diametro:D→Diameter`, `Passo:D→Pitch`, `Comprimento:D→Length`, `Deslocamento:D→Offset`, `InverterInicio:B→FlipStart`, `Esquerda:B→LeftHand`, `Folga:D→Clearance`. `PadraoRosca()`; `Summary` é resultado calculado, não campo de entrada. Manter chamada antiga, que resolve face pelo ID da operação; na forma completa exigir face cilíndrica concreta (eixo externo ou furo interno), `custom` com nominal e passo positivos, tipo ISO existente, comprimento 0=face inteira. A esquerda muda o sentido da hélice, não trocar apenas aparência. Teste de malha fechada e volume é obrigatório, pois os testes atuais de rosca falham no fallback Pascal.

`TEngrenagem`: `Tipo:S→Spec.Kind` (`external/internal/rack`); `DentesTipo:S→Spec.Teeth` (`straight/helical/herringbone`); `Modulo:D→Spec.Module`; `Dentes:I→Spec.Count`; `Pressao:D→Spec.Pressure`; `Helice:D→Spec.Helix`; `Esquerda:B→Spec.LeftHand`; `Largura:D→Spec.Width`; `Correcao:D→Spec.Shift`; `Folga:D→Spec.Backlash`; `Furo:D→Spec.Bore`; `ChavetaLargura:D→Spec.KeyWidth`; `ChavetaProfundidade:D→Spec.KeyDepth`; `DiametroExterno:D→Spec.OuterD`; `AlturaCremalheira:D→Spec.RackHeight`; `TolCorda:D→Spec.ChordTol`; `Plano:S→PlaneRef`; `Centro:S→CenterRef`; `Giro:D→Angle`; `Inverter:B→Reverse`; `Deslocamento:D→Offset`; `Mesclar:B→Merge`. `PadraoEngrenagem()` copia `CadGearDefaults` e posicionamento do construtor. Não confundir módulo normal e transversal. Curta (3 argumentos) override explícito: externa reta, furo 0, pressão default, plano frontal, sem mesclar; intermediária (5) seleciona tipo e dentes; completa (1) aceita todos os campos. Validar `CadGearValidate` antes de formar peça; opções sem sentido para o tipo devem ser explicitamente rejeitadas ou documentadas como inativas somente se o modelo visual fizer o mesmo.

### 4.6 Inicializadores e auxiliares

Registros: cada `Padrao...` é uma forma única e completa; não escolher valores pelo modelo de linguagem. Além dos citados, `PadraoPadraoLinear():TPadraoLinear`, `PadraoEspelho():TEspelho`. `PadraoExtrusao`, `PadraoRevolucao`, `PadraoVarredura` recebem `Corte:B`. Nomes redundantes podem ser revisados antes de congelar a API; não publicar aliases sem controle de versão. Inicializadores e catálogos devem usar defaults reais do núcleo e documentar overrides das chamadas reduzidas. `RefPlano/RefEixo` conferem kind/ID; `RefFace` confere nome estável na feature reconstruída; `RefAresta` utiliza `CadEdgeRef`; `RefVertice` resolve uma referência que o núcleo já entende; `RefPonto` usa `SketchPointRef`; `RefLinha` exige linha real. `CorpoDaOperacao` retorna referência de corpo existente (somente se inequívoco); `ListarFaces`/`ListarCorpos` retornam dados efetivos e não nomes estimados.

`Parametro(Id,Chave,Expressao)`: permitir apenas parâmetros numéricos da operação conhecidos pelo registro, coerentes com `SetNumParam`/expressões, validar e reconstruir em cópia. `MedirVolume` e medidas do agente obtêm da reconstrução, não do valor pedido. `Renomear` valida unicidade e dependências dos nomes, de acordo com `Doc` e UI. IDs inválidos, referências perdidas e operações não encontradas são erros. Todas as funções de consulta são somente leitura.

## 5. Transação, injeção e consistência com o visual

1. O executor atual usa documento de trabalho e o comentário da API avisa que, após erro, a cópia contém passos parciais. Aproveitar isso para prévia/diagnóstico, mas **nunca** sobrescrever o documento do usuário ao falhar.
2. Implementar `ModoNovo` e `ModoEditar` explícitos no executor/UI. `ModoNovo` inicia `NewPart`; `ModoEditar` parte de cópia obtida pelo JSON do documento existente e mantém todos os IDs, folha, material, rig, referências e rollback conforme política confirmada. Não chamar `NewPart` no modo editar. Se não houver rollback suportado para injeção, recusar e solicitar fim da árvore; não alterar ordem silenciosamente.
3. Criar operação pelo mesmo construtor/`Doc.AddFeature`, preencher campos, validar, rodar solver para esboços, chamar `RB.Rebuild`, conferir estado de toda a cadeia e dados de malha, acumular `Step`. Em caso de `fsError`, parar (o diálogo visual deixa o usuário manter feature vermelha; o script não pode escolher isso sozinho). Avisos devem aparecer com linha e IDs, sem conversão em sucesso geométrico.
4. Após reconstrução apresentar prévia, medidas, comparação com o pedido e operações geradas. Se cancelar, preservar original byte a byte na representação JSON e restaurar caches da vista. Confirmar aplica a cópia, atualiza `View.ModelChanged`, árvore/status e undo. Cada feature deve produzir um passo de undo, agrupando entidades da mesma ação visual. Nunca publicar meia peça como completa.
5. Definir retorno de ID de referência (feature, entity, cota) na tabela; não reutilizar ID se `DeleteFeature` recusar dependência. Garantir que o `.mcad` aberto por outro módulo continue legível. Definir e testar falta de OCCT com rejeição explicada por capacidade, não uma tentativa de geometria diferente em silêncio.
6. Não expor `TFileStream`, shell, rede, APIs de máquina, ponteiros, acesso a arquivos ou funções de host fora do catálogo. Limitar fonte, instruções, quantidade de operações/temp e memória; manter proteção a loop e cancelamento. O catálogo atual tem 65.536 de fonte e 500 passos; registrar limites efetivos no relatório de execução.

## 6. Manual para IA geradora de código

**Usar somente o catálogo de capacidades efetivamente informado pelo executável.** O esquema acima é o destino v1; não presumir que ele esteja instalado. Antes de gerar código:

1. Obter pedido: tipo de peça, medidas e unidade, tolerância se explicitamente pedida, material se necessário, furo/posição/eixo, saída esperada. Se faltar dado obrigatório, perguntar. Não escolher porca M8 por conveniência se o usuário não especificou medida.
2. Definir sistema de referência e esboços. Em geral, trabalhar em milímetros e plano superior; usar ID real da operação ou funções de referência, nunca adivinhar `plane:7`, nomes de faces ou corpo.
3. Selecionar a assinatura mais curta que expresse **exatamente** a intenção; ampliar para a completa quando início, alvo, direção 2, inclinação, recurso fino, seleção, escopo, rosca especial ou ajuste de furo forem necessários. Se um campo for omitido, o default tem de corresponder ao requisito e ser conhecido pela versão instalada.
4. Inicializar todo registro de opções por `Padrao...`. Não usar valores mágicos fora dos enums nem ignorar valores não finitos. Manter unidades e decimal ponto. Não fabricar arquivo/resultado medido; escrever script apenas com comandos disponíveis.
5. Executar em sandbox/cópia somente se o usuário autorizou execução pelo aplicativo; validar geometria real. Se falhar, informar linha/coluna, operação e motivo. Propor correção sem trocar silenciosamente dimensão, núcleo ou feature.

### Exemplo de geração (PROPOSTA)

Pedido: plano afastado 20 mm, placa de 50 × 30 × 8 mm, simétrica ao novo plano; um furo passante Ø5 no centro. Assumir material somente se não for necessário, sem inventar tolerância.

```pascal
var P, E, Corpo, Posicoes, F: Integer;
    Ex: TExtrusao;
    Fu: TFuro;
begin
  NovaPeca('Placa');
  P := Plano(RefPlano(PlanoPadrao('superior')), 20);
  E := Esboco(RefPlano(P), 'Perfil');
  Retangulo(0, 0, 50, 30);
  FinalizarEsboco(E);
  Ex := PadraoExtrusao(False);
  Ex.Direcao1.Condicao := 'mid_plane';
  Ex.Direcao1.Profundidade := 8;
  Corpo := Extrudar(E, Ex);
  Posicoes := EsbocoNaFace(Corpo, 'topo');
  Ponto(0, 0);
  FinalizarEsboco(Posicoes);
  Fu := PadraoFuro;
  Fu.Esboco := Posicoes;
  Fu.Tipo := 'simple';
  Fu.Diametro := 5;
  Fu.Condicao := 'through_all';
  F := Furo(Fu);
  Mostrar('Volume: ' + Numero(Volume));
end.
```

Volume teórico sem filetes = 50 × 30 × 8 − π × 2,5² × 8 ≈ 11.842,920 mm³. Essa conta é **referência de teste**, não evidência de medição: comparar `RB.TotalVolume` dentro de tolerância justificada pelo núcleo/teste. A IA deve relatar o resultado realmente medido e a divergência. Esse exemplo não está executável no interpretador v0.

## 7. Integração com o editor e catálogo legível por máquina

Criar editor (ou integrar onde o projeto já possuir editor de Pascal) com ação em Ferramentas, lista de comandos agrupada, parâmetros obrigatórios/desativados, prévia, destaque de assinatura, mensagens localizadas nos idiomas do MultiCAD. A lista do editor e a fonte de ajuda da IA são o mesmo catálogo. Manifesto de capacidades, gerado pela versão compilada, por exemplo:

```json
{
  "format": "multicad-modelscript-api",
  "version": "1.0",
  "kernel": "pascal",
  "methods": [
    {"name":"Extrudar","arity":1,"params":[{"name":"Altura","type":"Double","unit":"mm"}],"returns":"Integer","implemented":true,"full":false},
    {"name":"Extrudar","arity":3,"implemented":false,"full":false},
    {"name":"Extrudar","arity":2,"implemented":false,"full":true}
  ]
}
```

Exemplo ilustrativo de catálogo em desenvolvimento, não snapshot de executável. Cada entrada publicada precisa da lista integral de parâmetros/records, condições, defaults, enums, versão e disponibilidade no núcleo. Métodos não implementados podem constar em catálogo de planejamento, mas nunca ser aceitos pelo gerador como executáveis. O gerador deve verificar a versão instalada antes de criar script.

## 7.1 Integração oficial MultiCAD ↔ MNote2 e IA configurada

Decisão do usuário: o MultiCAD aceita, cria e modifica scripts; a IA configurada no projeto recebe as orientações reais dos comandos e pode gerar peças; o MultiCAD chama o MNote2 para edição/execução; ambos os MNote2 (repositório independente e cópia `mnote2/` da MultiSuite) reconhecem a linguagem nativamente. A cópia da MultiSuite deve ser sincronizada com a versão independente, preservando as integrações específicas da suíte. O repositório antigo MNote não entra no escopo.

**Arquivos.** Adotar extensão de projeto de linguagem `.mcscript` (proposta), mantendo leitura dos exemplos `.pas` existentes mediante escolha explícita da linguagem. Pascal genérico continua identificado como Pascal. Salvar UTF-8, conservar linhas e comentários. O script não deve conter credencial nem o caminho específico da máquina. Um script pode ser associado à peça como origem opcional; alterações de código só afetam a geometria quando o usuário executar e confirmar explicitamente. Exportar o script da peça não é reconstrução automática de históricos incompatíveis: indicar operações não representáveis pelo catálogo.

**Contrato de execução.** O MultiCAD possui exclusivamente o motor de modelagem. MNote2 detecta `.mcscript`, fornece editor e envia a solicitação ao executável MultiCAD registrado pela MultiSuite. Comandos propostos: `multicad --script <arquivo> --mode new|edit --result <pasta-autorizada>` e `multicad --script-capabilities <arquivo-json>`. Não introduzir flags como se já existissem: validar análise de argumentos, caminhos com espaço/acento, instância única, resultado estruturado de compilação/execução, código de saída e cancelamento. Não aceitar caminho arbitrário fora do diretório autorizado; não criar peça ou abrir máquina ao apenas abrir um script. O MultiCAD lança MNote2 com `--file <caminho>` já usado na suíte, e o MNote2 oferece **Verificar**, **Executar no MultiCAD**, **Cancelar** e navegação de erro para linha/coluna. Se MultiCAD não estiver registrado ou estiver em versão incompatível, mostrar mensagem útil, sem fallback oculto. O modo editar exige identidade da peça selecionada e confirmação no MultiCAD; resultado é prévia/transação, não alteração silenciosa.

**Linguagem nativa em MNote2.** Registrar `MultiCAD Script` como linguagem distinta no seletor, associação de extensão e configuração persistida; reaproveitar o highlighter Pascal onde adequado, mas acrescentar as palavras/funções do manifesto. Igualar os recursos disponíveis para outras linguagens da versão independente: realce de sintaxe, autocomplete por símbolo e assinatura com parâmetros, dicas/contexto de tipos e records, snippets do catálogo, documentação de comando, navegação/diagnóstico, indentação, pesquisa, seleção de linguagem, abrir/salvar, executar/verificar/cancelar quando aplicável, saída de execução, configuração por projeto e integração de IA se já existir. Primeiro inventariar os recursos efetivamente existentes no MNote2, sem supor nomes de unidades ou implementações; cada recurso deve ter caso de teste. O catálogo vem do executável MultiCAD ou de manifesto versionado de uma versão compatível; o editor não registra comandos ainda planejados nem roda Pascal Script genérico como substituto do CAD.

**IA configurada.** Usar a configuração de IA já existente no MultiCAD/MultiProject e as permissões de envio estabelecidas. Enviar o pedido e o subconjunto implementado do catálogo (assinaturas, tipos, enums/defaults, exemplos, unidades, capacidades do núcleo, validações, limitações e contrato de retorno). Solicitar somente script Pascal MultiCAD, sem comandos externos, e validar localmente antes de permitir execução. Não incluir chave nos prompts, logs ou artefatos; não substituir provedores. Medidas faltantes viram pergunta, não invenção. Permitir editar/regerar script com revisão explícita, mostrar diferenças, medir geometria reconstruída e comunicar a confirmação da peça ao MultiProject pelo contrato CAD6, se aplicável. A IA pode emitir script para modelagem local; no fluxo de tarefa autônoma CAD6, continuar exigindo a lista tipada e a aprovação prevista no contrato, com adaptador que reutilize os mesmos comandos de modelagem.

**Sincronização:** inventariar diferenças entre o MNote2 independente (ramo principal real, confirmar se `main` ou `master`) e a cópia `mnote2/` no MultiCNC. Implementar suporte de linguagem em frente isolada no repositório independente; validar todos os recursos existentes e novos; então portar os commits ou fontes selecionados à cópia da MultiSuite, mantendo `--file`, firmware, manifestos, integração MultiArm e futuras alterações exclusivas da suíte. Não sobrescrever a árvore do fork ou trazer binários, senhas, configurações pessoais e bibliotecas desnecessárias. Comparar funcionalidades com matriz de regressão nos dois repositórios antes de integrar aos ramos principais. Não tocar no MNote antigo.

## 8. Plano de implementação e aceitação

| Etapa | Entrega | Critério de aceitação |
|---|---|---|
| MS0 | Auditoria e baseline | Compilar/testar `test_model_script`, `test_multicad`, `test_cad_import`, `test_hlr`; documentar ambiente e falhas atuais sem mascará-las. Validar overload e ABI do motor. |
| MS1 | Catálogo e resolvedor | ≤3 assinaturas; exatamente uma completa; todos os 27 legados preservados; dispatch por aridade e erros/colunas reais. |
| MS2 | Esboços, referências, Plano/Eixo | Todas as nove modalidades de plano derivado, cinco de eixo, dados reais das referências; solver, edição e esboço independente; comparação visual/script. |
| MS3 | Extrusão, corte e furos | Campo a campo completo, três formas por método, condições válidas/inválidas, duas direções, fino, escopo; prova de igualdade com a UI. |
| MS4 | Revolução, varredura, loft, operações mecânicas | Todos os records e assinaturas completas da seção 4; dependência OCCT, paridade de geometria, volume, estados de erro. |
| MS5 | Editor e injeção | Novo/editar, prévia, cancelamento, seleção, undo, persistência, teclas, localização, manifesto real e manual sincronizado. |
| MS6 | Ferramentas ampliadas e integração | Completar catálogo de esboço e recursos visuais restantes após inventário; IA/MultiProject somente com contrato CAD6 e autorização; versão homologada. |
| MS7 | CLI do MultiCAD e scripts persistidos/associados a peças | Abrir, criar, modificar, salvar e executar `.mcscript`; exposição de capacidades; execução em cópia, resultados com linha/coluna, revisão da peça e exportação do script quando representável. |
| MS8 | IA configurada e geração | Catálogo somente do que está implementado; prompt com especificação e referências; script validado, prévia, revisão, medidas reais e confirmação; simulação e teste com IA real autorizada. |
| MS9 | MNote2 independente | Linguagem nativa com recursos em paridade com linguagens atuais, autocomplete por overload, snippets, help, execução e diagnósticos do MultiCAD. Validar no ramo de implementação antes de levar ao principal. |
| MS10 | MNote2 da MultiSuite | Sincronizar a implementação validada do independente, preservar funcionalidades da suíte e executar ida/volta MultiCAD → MNote2 → MultiCAD, incluindo arquivos com espaços, acentos, versão incompatível e cancelamento. |

### 8.1 Matriz de regressão obrigatória

| Caso | Prova |
|---|---|
| Legado | Os 27 comandos continuam registrados; exemplos 01 a 04 compilam e regressões executam, sem reescrever para evitar testes de volume/rosca. |
| Sobrecarregar | Testar todas as assinaturas ao menos uma vez; aridade inválida, tipo inválido, chamada aninhada, comentários/strings, parâmetros multilinha, rede/arquivos proibidos. |
| Plano | Comparar Frame/normal/distância/ângulo de cada tipo com criação pela UI; rejeitar tipo/referência faltante; testar Count e IDs reais. |
| Extrusão | Bloco 40×20×10=8.000 mm³; curta/intermediária/completa produzem os mesmos params/volume; plano médio 10 total; início offset/superfície/vértice; corte passante; dois sentidos; alvo; fino; mesclar/novo corpo; escopo em dois corpos; parâmetros desativados incompatíveis. |
| Furo | Passante, cego, roscado, rebaixado, escareado, tabela e posições; o resultado não deve ser confundido com hélice modelada. |
| Esboços | Restrições/cotas persistidas, alteração de expressão reconstrói, perfil aberto válido para caminho/nervura, inválido para ressalto convencional; referências associativas e removidas. |
| Operações | Teste unitário de cada campo da forma completa e combinação válida; referências e condições inválidas; invariantes de volume, malha fechada/orientada e dimensões. |
| Núcleo | Rodar Pascal e OCCT quando instalados, marcar explicitamente não testado se indisponível; não contar test_draft pulado como aprovação real. |
| UI vs script | Criar mesma peça duas vezes, uma pelo PropertyManager outra pelo script: comparar JSON de `params` normalizado por IDs, dependências, medidas, topologia e imagens. Testar edição pós-script em cada painel. |
| Transação | JSON antes e após execução inválida/cancelada idêntico; peça existente conserva IDs; undo por feature, redo, salvar/reabrir `.mcad`; sessão sem rede/arquivos/máquina. |
| Interface | Ativar editor, colar script, erro em linha, interromper laço, prévia/aplicar, editar feature gerada; verificar DPI e idiomas segundo regras existentes do projeto. |

Comandos de referência existentes: `python tools/verify_suite.py console multicad`, `lazbuild multicad/tests/test_model_script.lpi`, `lazbuild multicad/src/app/multicad.lpi`; novos testes sugeridos `test_model_script_overloads`, `test_model_script_parity`, `test_model_script_ui`. No Linux seguir instruções do repositório (`xvfb-run` para UI). Guardar comandos, commit, saída completa, checks reais, capacidades e limitações. Não aumentar timeout nem pular verificação para obter verde. O objetivo é equivalência de operação visual, não simplesmente um script que compile.

## 9. Fontes e rastreabilidade

- [Linguagem atual](https://github.com/marcelomaurin/multicnc/blob/fila/multicad/src/features/multicad_modelscript.pas), [classes de features](https://github.com/marcelomaurin/multicnc/tree/fila/multicad/src/features), [referências](https://github.com/marcelomaurin/multicnc/blob/fila/multicad/src/features/multicad_refgeom.pas), [esboço](https://github.com/marcelomaurin/multicnc/blob/fila/multicad/src/sketch/multicad_sketch.pas).
- [PropertyManager](https://github.com/marcelomaurin/multicnc/blob/fila/multicad/src/ui/multicad_propman.pas), [janela principal](https://github.com/marcelomaurin/multicnc/blob/fila/multicad/src/app/multicad_main.pas), [documento](https://github.com/marcelomaurin/multicnc/blob/fila/multicad/src/core/multicad_document.pas).
- [Exemplos](https://github.com/marcelomaurin/multicnc/tree/fila/projects/samples/multicad), [test_model_script](https://github.com/marcelomaurin/multicnc/blob/fila/multicad/tests/test_model_script.lpr), [fila CAD0–CAD6](https://github.com/marcelomaurin/multicnc/blob/fila/multicad/docs/tarefas/README.md).
- Fonte local do motor: `C:\lazarus\components\PascalScript\Source\uPSCompiler.pas`, `TPSPascalCompiler.AddDelphiFunction`; `uPSRuntime.pas`, `RegisterDelphiMethod` — auditado por leitura, não por execução nesta entrega.

**Estado da entrega:** especificação baseada nos fontes e capturas reais, ainda sem alteração do interpretador ou compilação de comandos propostos. Implementar após coordenação com a IA responsável pelo MultiCAD; não declarar a API v1 disponível até validar toda a matriz.


## Estado da implementação (28/12/2026)

A frente isolada `multicad-script-v1` implementou um subconjunto experimental, identificado pelo catálogo `0.1-overloads`. O inventário em `--script-capabilities novo.json` é a fonte de verdade: 38 nomes e 53 assinaturas registradas. As tabelas de especificação 1.0 deste documento **não implicam que todos os comandos e todos os controles já foram implementados**.

- Plano, eixo, esboço, extrusão, corte e furo com sobrecargas; registros completos TExtrusao, TDirecaoExtrusao e TFuro. Máximo três assinaturas por nome registrado. Plano com quantidade superior a 1 é rejeitado.
- Novo teste de integração: 34 verificações aprovadas, zero falhas, FPC Windows com kernel Pascal. Inclui volume, malha fechada, opções completas, linha de erro e variável legada chamada furo. A suíte histórica ainda precisa ser reexecutada integralmente após a correção: antes dela foram 17 aprovados/3 falhas, incluindo rosca e placa.
- CLI: `multicad --script arquivo.mcscript --result novo.json --output nova.mcad --mode new`. Sem output é verificação em documento temporário; não modifica documento aberto nem sobrescreve saídas. Injeção em documento existente e conversão completa da árvore visual em script estão pendentes.
- Unidade de menu Script MultiCAD compilada no Windows: criar, abrir MNote2 e gerar proposta de script pela IA de texto configurada. Antes de gravar a resposta, interpreta em documento temporário, valida malhas e exige confirmação. Ainda não foi testada a interface completa ou uma chamada real ao provedor de IA.
- MNote2: extensão .mcscript, realce sintático Pascal, autocomplete com assinaturas agrupadas e execução pelo CLI do CAD. `MNOTE_MULTICAD_EXE` define o caminho do MultiCAD, `MNOTE_MULTICAD_CATALOG` pode indicar catálogo JSON; `MULTICAD_MNOTE2_EXE` define o MNote2 a abrir. Módulo do editor testado por console gerando peça de 8000 mm³.
- A IA do MNote2 recebe o guia operacional e o catálogo no chat e nas ações de código, especialmente com arquivo .mcscript ativo. Documento operacional em `mnote2/docs/MultiCAD Script - Comandos para IA.md` e no repositório independente MNote2, master. A integração completa da GUI/IA, ferramentas específicas da linguagem, edição de peça existente, cobertura visual integral, sincronização geral de todas as funcionalidades do MNote2 e testes OCCT/Linux ainda precisam de homologação.
