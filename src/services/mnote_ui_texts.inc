const
  UI_TEXTS: array[0..248] of TMNoteUIText = (
  (Source: 'Assistente de Novo Projeto (Wizard + IA)';
   Values: ('Assistente de Novo Projeto (Wizard + IA)', 'New Project Wizard', 'Asistente de nuevo proyecto', 'Мастер создания проекта', 'Assistant de nouveau projet', 'Assistent für neue Projekte', '新規プロジェクトウィザード', '新建项目向导', 'नया प्रोजेक्ट विज़ार्ड', 'معالج إنشاء مشروع')),
  (Source: 'Novo Projeto Guiado por IA';
   Values: ('Novo Projeto Guiado por IA', 'AI-assisted New Project', 'Nuevo proyecto asistido por IA', 'Новый проект с ИИ', 'Nouveau projet assisté par IA', 'Neues KI-gestütztes Projekt', 'AI 支援の新規プロジェクト', 'AI 辅助新建项目', 'AI की मदद से नया प्रोजेक्ट', 'مشروع جديد بمساعدة الذكاء الاصطناعي')),
  (Source: '1. Projeto';
   Values: ('1. Projeto', '1. Project', '1. Proyecto', '1. Проект', '1. Projet', '1. Projekt', '1. プロジェクト', '1. 项目', '1. प्रोजेक्ट', '1. المشروع')),
  (Source: '2. Escopo IA';
   Values: ('2. Escopo IA', '2. AI Scope', '2. Alcance con IA', '2. Область работ с ИИ', '2. Périmètre IA', '2. KI-Projektumfang', '2. AI による範囲設定', '2. AI 定义范围', '2. AI से कार्यक्षेत्र', '2. النطاق بمساعدة الذكاء الاصطناعي')),
  (Source: '3. Banco de Dados';
   Values: ('3. Banco de Dados', '3. Database', '3. Base de datos', '3. База данных', '3. Base de données', '3. Datenbank', '3. データベース', '3. 数据库', '3. डेटाबेस', '3. قاعدة البيانات')),
  (Source: '4. Atividades';
   Values: ('4. Atividades', '4. Tasks', '4. Tareas', '4. Задачи', '4. Tâches', '4. Aufgaben', '4. タスク', '4. 任务', '4. कार्य', '4. المهام')),
  (Source: 'Etapa 1 de 4 - Identificação, Proposta e Destino';
   Values: ('Etapa 1 de 4 - Identificação, Proposta e Destino', 'Step 1 of 4 - Name, proposal and location', 'Paso 1 de 4 - Nombre, propuesta y destino', 'Шаг 1 из 4 — Название, предложение и папка', 'Étape 1 sur 4 - Nom, proposition et destination', 'Schritt 1 von 4 - Name, Vorschlag und Ziel', '手順 1/4 — 名前・提案・保存先', '第 1 步，共 4 步 — 名称、提案和目标位置', 'चरण 1/4 — नाम, प्रस्ताव और गंतव्य', 'الخطوة 1 من 4 — الاسم والمقترح والوجهة')),
  (Source: 'Etapa 2 de 4 - Especificação & Arquitetura assistida por IA';
   Values: ('Etapa 2 de 4 - Especificação & Arquitetura assistida por IA', 'Step 2 of 4 - AI-assisted specification and architecture', 'Paso 2 de 4 - Especificación y arquitectura con IA', 'Шаг 2 из 4 — Спецификация и архитектура с ИИ', 'Étape 2 sur 4 - Spécification et architecture assistées par IA', 'Schritt 2 von 4 - KI-gestützte Spezifikation und Architektur', '手順 2/4 — AI 支援の仕様と設計', '第 2 步，共 4 步 — AI 辅助规格和架构', 'चरण 2/4 — AI की मदद से विनिर्देश और आर्किटेक्चर', 'الخطوة 2 من 4 — المواصفات والبنية بمساعدة الذكاء الاصطناعي')),
  (Source: 'Etapa 3 de 4 - Configuração de Banco de Dados';
   Values: ('Etapa 3 de 4 - Configuração de Banco de Dados', 'Step 3 of 4 - Database setup', 'Paso 3 de 4 - Configuración de la base de datos', 'Шаг 3 из 4 — Настройка базы данных', 'Étape 3 sur 4 - Configuration de la base de données', 'Schritt 3 von 4 - Datenbank konfigurieren', '手順 3/4 — データベース設定', '第 3 步，共 4 步 — 数据库设置', 'चरण 3/4 — डेटाबेस सेटअप', 'الخطوة 3 من 4 — إعداد قاعدة البيانات')),
  (Source: 'Etapa 4 de 4 - Plano de Atividades & Gerenciamento de Projeto';
   Values: ('Etapa 4 de 4 - Plano de Atividades & Gerenciamento de Projeto', 'Step 4 of 4 - Task plan and project management', 'Paso 4 de 4 - Plan de tareas y gestión del proyecto', 'Шаг 4 из 4 — План задач и управление проектом', 'Étape 4 sur 4 - Planification des tâches et gestion du projet', 'Schritt 4 von 4 - Aufgabenplanung und Projektverwaltung', '手順 4/4 — タスク計画とプロジェクト管理', '第 4 步，共 4 步 — 任务计划和项目管理', 'चरण 4/4 — कार्य योजना और प्रोजेक्ट प्रबंधन', 'الخطوة 4 من 4 — خطة المهام وإدارة المشروع')),
  (Source: 'Gerar Especificação com IA';
   Values: ('Gerar Especificação com IA', 'Generate specification with AI', 'Generar especificación con IA', 'Создать спецификацию с ИИ', 'Générer la spécification avec l’IA', 'Spezifikation mit KI erstellen', 'AI で仕様を作成', '使用 AI 生成规格', 'AI से विनिर्देश बनाएँ', 'إنشاء المواصفات بالذكاء الاصطناعي')),
  (Source: 'Use a IA para estruturar escopo, módulos e requisitos a partir da proposta.';
   Values: ('Use a IA para estruturar escopo, módulos e requisitos a partir da proposta.', 'Use AI to outline the scope, modules, and requirements from the proposal.', 'Usa la IA para definir el alcance, los módulos y los requisitos a partir de la propuesta.', 'Используйте ИИ, чтобы определить объём работ, модули и требования по предложению.', 'Utilisez l’IA pour définir le périmètre, les modules et les exigences à partir de la proposition.', 'Lassen Sie die KI Umfang, Module und Anforderungen aus dem Vorschlag ableiten.', '提案を基に AI で範囲・モジュール・要件を整理できます。', '使用 AI 从提案中梳理范围、模块和要求。', 'प्रस्ताव से कार्यक्षेत्र, मॉड्यूल और ज़रूरतें तय करने के लिए AI का उपयोग करें।', 'استخدم الذكاء الاصطناعي لتحديد النطاق والوحدات والمتطلبات بناءً على المقترح.')),
  (Source: 'Testar Conexão';
   Values: ('Testar Conexão', 'Test connection', 'Probar conexión', 'Проверить соединение', 'Tester la connexion', 'Verbindung testen', '接続をテスト', '测试连接', 'कनेक्शन जाँचें', 'اختبار الاتصال')),
  (Source: 'Permitir concluir sem conexão ativa (configurar banco depois)';
   Values: ('Permitir concluir sem conexão ativa (configurar banco depois)', 'Finish without an active connection (configure the database later)', 'Finalizar sin conexión activa (configurar la base de datos después)', 'Завершить без подключения (настроить базу позже)', 'Terminer sans connexion active (configurer la base plus tard)', 'Ohne aktive Verbindung abschließen (Datenbank später konfigurieren)', '接続せずに完了する（データベースは後で設定）', '允许在未连接时完成（稍后配置数据库）', 'सक्रिय कनेक्शन के बिना पूरा करें (डेटाबेस बाद में सेट करें)', 'الإنهاء دون اتصال نشط (تهيئة قاعدة البيانات لاحقًا)')),
  (Source: 'Atividades do Projeto';
   Values: ('Atividades do Projeto', 'Project tasks', 'Tareas del proyecto', 'Задачи проекта', 'Tâches du projet', 'Projektaufgaben', 'プロジェクトのタスク', '项目任务', 'प्रोजेक्ट के कार्य', 'مهام المشروع')),
  (Source: 'Gerar Atividades com IA';
   Values: ('Gerar Atividades com IA', 'Generate tasks with AI', 'Generar tareas con IA', 'Создать задачи с ИИ', 'Générer les tâches avec l’IA', 'Aufgaben mit KI erstellen', 'AI でタスクを作成', '使用 AI 生成任务', 'AI से कार्य बनाएँ', 'إنشاء المهام بالذكاء الاصطناعي')),
  (Source: '+ Adicionar Tarefa';
   Values: ('+ Adicionar Tarefa', '+ Add task', '+ Añadir tarea', '+ Добавить задачу', '+ Ajouter une tâche', '+ Aufgabe hinzufügen', '+ タスクを追加', '+ 添加任务', '+ कार्य जोड़ें', '+ إضافة مهمة')),
  (Source: 'Remover';
   Values: ('Remover', 'Remove', 'Quitar', 'Удалить', 'Supprimer', 'Entfernen', '削除', '移除', 'हटाएँ', 'إزالة')),
  (Source: 'Atividades criadas serão enviadas ao painel Tasks.';
   Values: ('Atividades criadas serão enviadas ao painel Tasks.', 'New tasks will appear in the Tasks panel.', 'Las tareas nuevas aparecerán en el panel de tareas.', 'Новые задачи появятся на панели задач.', 'Les nouvelles tâches apparaîtront dans le panneau des tâches.', 'Neue Aufgaben erscheinen im Aufgabenbereich.', '新しいタスクはタスクパネルに表示されます。', '新任务将显示在任务面板中。', 'नए कार्य टास्क पैनल में दिखाई देंगे।', 'ستظهر المهام الجديدة في لوحة المهام.')),
  (Source: 'Atividade / Tarefa';
   Values: ('Atividade / Tarefa', 'Task', 'Tarea', 'Задача', 'Tâche', 'Aufgabe', 'タスク', '任务', 'कार्य', 'مهمة')),
  (Source: 'Descrição';
   Values: ('Descrição', 'Description', 'Descripción', 'Описание', 'Description', 'Beschreibung', '説明', '描述', 'विवरण', 'الوصف')),
  (Source: 'Prioridade';
   Values: ('Prioridade', 'Priority', 'Prioridad', 'Приоритет', 'Priorité', 'Priorität', '優先度', '优先级', 'प्राथमिकता', 'الأولوية')),
  (Source: 'Área';
   Values: ('Área', 'Area', 'Área', 'Область', 'Domaine', 'Bereich', '分野', '领域', 'क्षेत्र', 'المجال')),
  (Source: 'Consultando IA para gerar especificação...';
   Values: ('Consultando IA para gerar especificação...', 'Generating the specification with AI…', 'Generando la especificación con IA…', 'ИИ создаёт спецификацию…', 'Génération de la spécification avec l’IA…', 'KI erstellt die Spezifikation…', 'AI が仕様を作成しています…', '正在使用 AI 生成规格…', 'AI विनिर्देश बना रहा है…', 'جارٍ إنشاء المواصفات بالذكاء الاصطناعي…')),
  (Source: 'Especificação gerada com IA. Revise ou edite antes de avançar.';
   Values: ('Especificação gerada com IA. Revise ou edite antes de avançar.', 'AI generated the specification. Review or edit it before continuing.', 'La IA generó la especificación. Revísala o edítala antes de continuar.', 'ИИ создал спецификацию. Проверьте или измените её перед продолжением.', 'L’IA a généré la spécification. Relisez-la ou modifiez-la avant de continuer.', 'KI-Spezifikation erstellt. Prüfen oder bearbeiten Sie sie vor dem Fortfahren.', 'AI が仕様を作成しました。続行する前に確認または編集してください。', 'AI 已生成规格。继续前请查看或编辑。', 'AI ने विनिर्देश बनाया। आगे बढ़ने से पहले उसकी समीक्षा या संपादन करें।', 'أنشأ الذكاء الاصطناعي المواصفات. راجعها أو حرّرها قبل المتابعة.')),
  (Source: 'IA indisponível; modelo base preenchido para edição.';
   Values: ('IA indisponível; modelo base preenchido para edição.', 'AI is unavailable. A starter template is ready to edit.', 'La IA no está disponible. Puedes editar la plantilla inicial.', 'ИИ недоступен. Начальный шаблон можно отредактировать.', 'L’IA est indisponible. Vous pouvez modifier le modèle initial.', 'KI ist nicht verfügbar. Die Vorlage kann bearbeitet werden.', 'AI を利用できません。初期テンプレートを編集できます。', 'AI 不可用。你可以编辑初始模板。', 'AI उपलब्ध नहीं है। शुरुआती टेम्पलेट संपादन के लिए तैयार है।', 'الذكاء الاصطناعي غير متاح. يمكنك تحرير القالب الأولي.')),
  (Source: 'Gerando plano de atividades com IA...';
   Values: ('Gerando plano de atividades com IA...', 'Generating the task plan with AI…', 'Generando el plan de tareas con IA…', 'ИИ составляет план задач…', 'Génération du plan de tâches avec l’IA…', 'KI erstellt den Aufgabenplan…', 'AI がタスク計画を作成しています…', '正在使用 AI 生成任务计划…', 'AI कार्य योजना बना रहा है…', 'جارٍ إنشاء خطة المهام بالذكاء الاصطناعي…')),
  (Source: '%d atividades geradas com IA.';
   Values: ('%d atividades geradas com IA.', 'AI generated %d tasks.', 'La IA generó %d tareas.', 'ИИ создал задач: %d.', 'L’IA a généré %d tâches.', 'KI hat %d Aufgaben erstellt.', 'AI が %d 件のタスクを作成しました。', 'AI 已生成 %d 项任务。', 'AI ने %d कार्य बनाए।', 'أنشأ الذكاء الاصطناعي %d من المهام.')),
  (Source: 'A IA não retornou um plano válido. A lista atual foi preservada.';
   Values: ('A IA não retornou um plano válido. A lista atual foi preservada.', 'AI returned no valid plan. The current list was kept.', 'La IA no devolvió un plan válido. Se conservó la lista actual.', 'ИИ не вернул допустимый план. Текущий список сохранён.', 'L’IA n’a pas fourni de plan valide. La liste actuelle a été conservée.', 'Die KI lieferte keinen gültigen Plan. Die aktuelle Liste wurde beibehalten.', 'AI から有効な計画が返りませんでした。現在のリストを保持しました。', 'AI 未返回有效计划。已保留当前列表。', 'AI ने कोई मान्य योजना नहीं दी। वर्तमान सूची सुरक्षित है।', 'لم يُرجع الذكاء الاصطناعي خطة صالحة. تم الاحتفاظ بالقائمة الحالية.')),
  (Source: 'Nova Atividade';
   Values: ('Nova Atividade', 'New task', 'Nueva tarea', 'Новая задача', 'Nouvelle tâche', 'Neue Aufgabe', '新規タスク', '新建任务', 'नया कार्य', 'مهمة جديدة')),
  (Source: 'Título da atividade:';
   Values: ('Título da atividade:', 'Task title:', 'Título de la tarea:', 'Название задачи:', 'Titre de la tâche :', 'Aufgabentitel:', 'タスク名:', '任务名称：', 'कार्य का शीर्षक:', 'عنوان المهمة:')),
  (Source: 'Descrição:';
   Values: ('Descrição:', 'Description:', 'Descripción:', 'Описание:', 'Description :', 'Beschreibung:', '説明:', '描述：', 'विवरण:', 'الوصف:')),
  (Source: 'Conexão validada com sucesso!';
   Values: ('Conexão validada com sucesso!', 'Connection verified.', 'Conexión verificada.', 'Соединение проверено.', 'Connexion vérifiée.', 'Verbindung geprüft.', '接続を確認しました。', '连接验证成功。', 'कनेक्शन सत्यापित हुआ।', 'تم التحقق من الاتصال.')),
  (Source: 'Selecione a pasta de destino.';
   Values: ('Selecione a pasta de destino.', 'Select the destination folder.', 'Selecciona la carpeta de destino.', 'Выберите папку назначения.', 'Sélectionnez le dossier de destination.', 'Wählen Sie den Zielordner aus.', '保存先フォルダーを選択してください。', '请选择目标文件夹。', 'गंतव्य फ़ोल्डर चुनें।', 'اختر مجلد الوجهة.')),
  (Source: 'Informe o nome do projeto.';
   Values: ('Informe o nome do projeto.', 'Enter the project name.', 'Introduce el nombre del proyecto.', 'Введите название проекта.', 'Saisissez le nom du projet.', 'Geben Sie den Projektnamen ein.', 'プロジェクト名を入力してください。', '请输入项目名称。', 'प्रोजेक्ट का नाम दर्ज करें।', 'أدخل اسم المشروع.')),
  (Source: 'Informe um nome de arquivo válido para o projeto.';
   Values: ('Informe um nome de arquivo válido para o projeto.', 'Enter a valid project filename.', 'Introduce un nombre de archivo válido para el proyecto.', 'Введите допустимое имя файла проекта.', 'Saisissez un nom de fichier valide pour le projet.', 'Geben Sie einen gültigen Dateinamen für das Projekt ein.', '有効なプロジェクトのファイル名を入力してください。', '请输入有效的项目文件名。', 'मान्य प्रोजेक्ट फ़ाइल नाम दर्ज करें।', 'أدخل اسم ملف صالحًا للمشروع.')),
  (Source: 'Já existe um projeto ou banco com esse nome na pasta selecionada.';
   Values: ('Já existe um projeto ou banco com esse nome na pasta selecionada.', 'A project or database with that name already exists in the selected folder.', 'Ya existe un proyecto o una base de datos con ese nombre en la carpeta seleccionada.', 'В выбранной папке уже есть проект или база с таким именем.', 'Un projet ou une base porte déjà ce nom dans le dossier sélectionné.', 'Im ausgewählten Ordner gibt es bereits ein Projekt oder eine Datenbank mit diesem Namen.', '選択したフォルダーに同じ名前のプロジェクトまたはデータベースがあります。', '所选文件夹中已存在同名项目或数据库。', 'चुने गए फ़ोल्डर में इस नाम का प्रोजेक्ट या डेटाबेस पहले से है।', 'يوجد مشروع أو قاعدة بيانات بهذا الاسم في المجلد المحدد.')),
  (Source: 'Selecione o tipo de banco de dados.';
   Values: ('Selecione o tipo de banco de dados.', 'Select the database type.', 'Selecciona el tipo de base de datos.', 'Выберите тип базы данных.', 'Sélectionnez le type de base de données.', 'Wählen Sie den Datenbanktyp aus.', 'データベースの種類を選択してください。', '请选择数据库类型。', 'डेटाबेस का प्रकार चुनें।', 'اختر نوع قاعدة البيانات.')),
  (Source: 'Informe o arquivo SQLite.';
   Values: ('Informe o arquivo SQLite.', 'Enter the SQLite filename.', 'Indica el archivo SQLite.', 'Укажите файл SQLite.', 'Indiquez le fichier SQLite.', 'Geben Sie die SQLite-Datei an.', 'SQLite ファイルを指定してください。', '请指定 SQLite 文件。', 'SQLite फ़ाइल चुनें।', 'حدد ملف SQLite.')),
  (Source: 'Informe o hostname do banco.';
   Values: ('Informe o hostname do banco.', 'Enter the database host.', 'Indica el servidor de la base de datos.', 'Укажите сервер базы данных.', 'Indiquez l’hôte de la base de données.', 'Geben Sie den Datenbankhost ein.', 'データベースのホストを指定してください。', '请指定数据库主机。', 'डेटाबेस होस्ट दर्ज करें।', 'حدد مضيف قاعدة البيانات.')),
  (Source: 'Informe o banco de dados.';
   Values: ('Informe o banco de dados.', 'Enter the database name.', 'Indica el nombre de la base de datos.', 'Укажите имя базы данных.', 'Indiquez le nom de la base de données.', 'Geben Sie den Datenbanknamen ein.', 'データベース名を指定してください。', '请指定数据库名称。', 'डेटाबेस का नाम दर्ज करें।', 'حدد اسم قاعدة البيانات.')),
  (Source: 'Informe ou gere com IA a especificação do projeto.';
   Values: ('Informe ou gere com IA a especificação do projeto.', 'Enter the project specification or generate it with AI.', 'Introduce la especificación del proyecto o genérala con IA.', 'Введите спецификацию проекта или создайте её с помощью ИИ.', 'Saisissez la spécification du projet ou générez-la avec l’IA.', 'Geben Sie die Projektspezifikation ein oder lassen Sie sie mit KI erstellen.', 'プロジェクト仕様を入力するか、AI で作成してください。', '请输入项目规格，或使用 AI 生成。', 'प्रोजेक्ट विनिर्देश दर्ज करें या AI से बनाएँ।', 'أدخل مواصفات المشروع أو أنشئها بالذكاء الاصطناعي.')),
  (Source: 'Conexão inválida: ';
   Values: ('Conexão inválida: ', 'Invalid connection: ', 'Conexión no válida: ', 'Недопустимое соединение: ', 'Connexion non valide : ', 'Ungültige Verbindung: ', '接続が無効です: ', '连接无效：', 'अमान्य कनेक्शन: ', 'اتصال غير صالح: ')),
  (Source: 'Arquivo SQLite não encontrado.';
   Values: ('Arquivo SQLite não encontrado.', 'SQLite file not found.', 'No se encontró el archivo SQLite.', 'Файл SQLite не найден.', 'Fichier SQLite introuvable.', 'SQLite-Datei nicht gefunden.', 'SQLite ファイルが見つかりません。', '未找到 SQLite 文件。', 'SQLite फ़ाइल नहीं मिली।', 'لم يُعثر على ملف SQLite.')),
  (Source: 'Não foi possível preparar a pasta do projeto.';
   Values: ('Não foi possível preparar a pasta do projeto.', 'Could not prepare the project folder.', 'No se pudo preparar la carpeta del proyecto.', 'Не удалось подготовить папку проекта.', 'Impossible de préparer le dossier du projet.', 'Der Projektordner konnte nicht vorbereitet werden.', 'プロジェクトフォルダーを用意できませんでした。', '无法准备项目文件夹。', 'प्रोजेक्ट फ़ोल्डर तैयार नहीं हो सका।', 'تعذر إعداد مجلد المشروع.')),
  (Source: 'Não foi possível preparar os arquivos do projeto.';
   Values: ('Não foi possível preparar os arquivos do projeto.', 'Could not prepare the project files.', 'No se pudieron preparar los archivos del proyecto.', 'Не удалось подготовить файлы проекта.', 'Impossible de préparer les fichiers du projet.', 'Die Projektdateien konnten nicht vorbereitet werden.', 'プロジェクトファイルを用意できませんでした。', '无法准备项目文件。', 'प्रोजेक्ट फ़ाइलें तैयार नहीं हो सकीं।', 'تعذر إعداد ملفات المشروع.')),
  (Source: 'Não foi possível copiar o banco modelo: ';
   Values: ('Não foi possível copiar o banco modelo: ', 'Could not copy the database template: ', 'No se pudo copiar la base de datos de plantilla: ', 'Не удалось скопировать шаблон базы: ', 'Impossible de copier le modèle de base : ', 'Die Datenbankvorlage konnte nicht kopiert werden: ', 'データベーステンプレートをコピーできませんでした: ', '无法复制数据库模板：', 'डेटाबेस टेम्पलेट कॉपी नहीं हो सका: ', 'تعذر نسخ قالب قاعدة البيانات: ')),
  (Source: 'Não foi possível abrir o banco modelo SQLite.';
   Values: ('Não foi possível abrir o banco modelo SQLite.', 'Could not open the SQLite database template.', 'No se pudo abrir la plantilla SQLite.', 'Не удалось открыть шаблон SQLite.', 'Impossible d’ouvrir le modèle SQLite.', 'Die SQLite-Vorlage konnte nicht geöffnet werden.', 'SQLite テンプレートを開けませんでした。', '无法打开 SQLite 模板。', 'SQLite टेम्पलेट खुल नहीं सका।', 'تعذر فتح قالب SQLite.')),
  (Source: 'Não foi possível salvar os dados do projeto.';
   Values: ('Não foi possível salvar os dados do projeto.', 'Could not save project data.', 'No se pudieron guardar los datos del proyecto.', 'Не удалось сохранить данные проекта.', 'Impossible d’enregistrer les données du projet.', 'Die Projektdaten konnten nicht gespeichert werden.', 'プロジェクトデータを保存できませんでした。', '无法保存项目数据。', 'प्रोजेक्ट डेटा सेव नहीं हो सका।', 'تعذر حفظ بيانات المشروع.')),
  (Source: 'Não foi possível publicar o projeto. Confira se o nome está disponível.';
   Values: ('Não foi possível publicar o projeto. Confira se o nome está disponível.', 'Could not create the project. Check whether the name is available.', 'No se pudo crear el proyecto. Comprueba si el nombre está disponible.', 'Не удалось создать проект. Проверьте, свободно ли имя.', 'Impossible de créer le projet. Vérifiez que le nom est disponible.', 'Das Projekt konnte nicht erstellt werden. Prüfen Sie, ob der Name verfügbar ist.', 'プロジェクトを作成できませんでした。名前が使用可能か確認してください。', '无法创建项目。请检查名称是否可用。', 'प्रोजेक्ट बन नहीं सका। देखें कि नाम उपलब्ध है या नहीं।', 'تعذر إنشاء المشروع. تحقق من توفر الاسم.')),
  (Source: 'Não foi possível remover o banco criado parcialmente: ';
   Values: ('Não foi possível remover o banco criado parcialmente: ', 'Could not remove the partially created database: ', 'No se pudo eliminar la base de datos incompleta: ', 'Не удалось удалить частично созданную базу: ', 'Impossible de supprimer la base partiellement créée : ', 'Die teilweise erstellte Datenbank konnte nicht entfernt werden: ', '作成途中のデータベースを削除できませんでした: ', '无法移除部分创建的数据库：', 'आंशिक रूप से बना डेटाबेस हट नहीं सका: ', 'تعذر إزالة قاعدة البيانات المنشأة جزئيًا: ')),
  (Source: 'Project Master';
   Values: ('Visão geral do projeto', 'Project overview', 'Resumen del proyecto', 'Обзор проекта', 'Présentation du projet', 'Projektübersicht', 'プロジェクト概要', '项目概览', 'प्रोजेक्ट का अवलोकन', 'نظرة عامة على المشروع')),
  (Source: 'Project Name:';
   Values: ('Nome do projeto:', 'Project name:', 'Nombre del proyecto:', 'Название проекта:', 'Nom du projet :', 'Projektname:', 'プロジェクト名:', '项目名称：', 'प्रोजेक्ट का नाम:', 'اسم المشروع:')),
  (Source: 'Propose:';
   Values: ('Proposta:', 'Proposal:', 'Propuesta:', 'Предложение:', 'Proposition :', 'Vorschlag:', '提案:', '提案：', 'प्रस्ताव:', 'المقترح:')),
  (Source: 'Target:';
   Values: ('Destino:', 'Destination:', 'Destino:', 'Папка назначения:', 'Destination :', 'Ziel:', '保存先:', '目标位置：', 'गंतव्य:', 'الوجهة:')),
  (Source: 'Database:';
   Values: ('Banco de dados:', 'Database:', 'Base de datos:', 'База данных:', 'Base de données :', 'Datenbank:', 'データベース:', '数据库：', 'डेटाबेस:', 'قاعدة البيانات:')),
  (Source: 'Project Spec';
   Values: ('Especificação', 'Specification', 'Especificación', 'Спецификация', 'Spécification', 'Spezifikation', '仕様', '规格', 'विनिर्देश', 'المواصفات')),
  (Source: 'Spec:';
   Values: ('Especificação:', 'Specification:', 'Especificación:', 'Спецификация:', 'Spécification :', 'Spezifikation:', '仕様:', '规格：', 'विनिर्देश:', 'المواصفات:')),
  (Source: 'Hostname:';
   Values: ('Servidor:', 'Hostname:', 'Servidor:', 'Имя хоста:', 'Nom d’hôte :', 'Hostname:', 'ホスト名:', '主机名：', 'होस्ट नाम:', 'اسم المضيف:')),
  (Source: 'Schema:';
   Values: ('Esquema:', 'Schema:', 'Esquema:', 'Схема:', 'Schéma :', 'Schema:', 'スキーマ:', '架构：', 'स्कीमा:', 'المخطط:')),
  (Source: 'Banco:';
   Values: ('Banco de dados:', 'Database:', 'Base de datos:', 'База данных:', 'Base de données :', 'Datenbank:', 'データベース:', '数据库：', 'डेटाबेस:', 'قاعدة البيانات:')),
  (Source: 'Usuario:';
   Values: ('Usuário:', 'User:', 'Usuario:', 'Пользователь:', 'Utilisateur :', 'Benutzer:', 'ユーザー:', '用户：', 'उपयोगकर्ता:', 'المستخدم:')),
  (Source: 'Senha:';
   Values: ('Senha:', 'Password:', 'Contraseña:', 'Пароль:', 'Mot de passe :', 'Passwort:', 'パスワード:', '密码：', 'पासवर्ड:', 'كلمة المرور:')),
  (Source: 'Linguagem:';
   Values: ('Linguagem:', 'Language:', 'Lenguaje:', 'Язык:', 'Langage :', 'Sprache:', '言語:', '语言：', 'भाषा:', 'اللغة:')),
  (Source: 'Filtros:';
   Values: ('Filtros:', 'Filters:', 'Filtros:', 'Фильтры:', 'Filtres :', 'Filter:', 'フィルター:', '筛选器：', 'फ़िल्टर:', 'عوامل التصفية:')),
  (Source: 'Coincidir palavra inteira';
   Values: ('Coincidir palavra inteira', 'Match whole word', 'Coincidir palabra completa', 'Только целые слова', 'Mot entier', 'Nur ganze Wörter', '単語単位で一致', '全字匹配', 'पूरे शब्द से मिलान', 'مطابقة الكلمة كاملة')),
  (Source: 'Diferenciar maiúsculas/minúsculas';
   Values: ('Diferenciar maiúsculas/minúsculas', 'Match case', 'Distinguir mayúsculas y minúsculas', 'Учитывать регистр', 'Respecter la casse', 'Groß-/Kleinschreibung beachten', '大文字と小文字を区別', '区分大小写', 'बड़े और छोटे अक्षरों में अंतर करें', 'مطابقة حالة الأحرف')),
  (Source: 'Incluir subpastas';
   Values: ('Incluir subpastas', 'Include subfolders', 'Incluir subcarpetas', 'Включить подпапки', 'Inclure les sous-dossiers', 'Unterordner einbeziehen', 'サブフォルダーを含める', '包含子文件夹', 'सबफ़ोल्डर शामिल करें', 'تضمين المجلدات الفرعية')),
  (Source: 'Modo de pesquisa';
   Values: ('Modo de pesquisa', 'Search mode', 'Modo de búsqueda', 'Режим поиска', 'Mode de recherche', 'Suchmodus', '検索モード', '搜索模式', 'खोज मोड', 'وضع البحث')),
  (Source: 'Estendida (\n, \r, \t)';
   Values: ('Estendida (\n, \r, \t)', 'Extended (\n, \r, \t)', 'Extendida (\n, \r, \t)', 'Расширенный (\n, \r, \t)', 'Étendu (\n, \r, \t)', 'Erweitert (\n, \r, \t)', '拡張 (\n, \r, \t)', '扩展（\n、\r、\t）', 'विस्तृत (\n, \r, \t)', 'موسّع (\n، \r، \t)')),
  (Source: 'Expressão regular';
   Values: ('Expressão regular', 'Regular expression', 'Expresión regular', 'Регулярное выражение', 'Expression régulière', 'Regulärer Ausdruck', '正規表現', '正则表达式', 'रेगुलर एक्सप्रेशन', 'تعبير نمطي')),
  (Source: 'Informe o termo e clique em "Localizar todos".';
   Values: ('Informe o termo e clique em "Localizar todos".', 'Enter the search term and select Find all.', 'Introduce el término y selecciona Buscar todo.', 'Введите запрос и выберите «Найти все».', 'Saisissez le terme et sélectionnez Tout rechercher.', 'Geben Sie den Suchbegriff ein und wählen Sie Alle suchen.', '検索語を入力し、「すべて検索」を選択してください。', '输入搜索词，然后选择“查找全部”。', 'खोज शब्द दर्ज करें और सभी खोजें चुनें।', 'أدخل عبارة البحث واختر «بحث عن الكل».')),
  (Source: 'Arquivo';
   Values: ('Arquivo', 'File', 'Archivo', 'Файл', 'Fichier', 'Datei', 'ファイル', '文件', 'फ़ाइल', 'ملف')),
  (Source: 'Linha';
   Values: ('Linha', 'Line', 'Línea', 'Строка', 'Ligne', 'Zeile', '行', '行', 'पंक्ति', 'السطر')),
  (Source: 'Col';
   Values: ('Col', 'Col', 'Col', 'Столбец', 'Col.', 'Spalte', '列', '列', 'स्तंभ', 'العمود')),
  (Source: 'Trecho';
   Values: ('Trecho', 'Excerpt', 'Fragmento', 'Фрагмент', 'Extrait', 'Ausschnitt', '抜粋', '片段', 'अंश', 'مقتطف')),
  (Source: 'Todas as linguagens (*.*)';
   Values: ('Todas as linguagens (*.*)', 'All languages (*.*)', 'Todos los lenguajes (*.*)', 'Все языки (*.*)', 'Tous les langages (*.*)', 'Alle Sprachen (*.*)', 'すべての言語 (*.*)', '所有语言 (*.*)', 'सभी भाषाएँ (*.*)', 'جميع اللغات (*.*)')),
  (Source: 'Selecione a pasta para pesquisar';
   Values: ('Selecione a pasta para pesquisar', 'Select the search folder', 'Selecciona la carpeta de búsqueda', 'Выберите папку для поиска', 'Sélectionnez le dossier de recherche', 'Suchordner auswählen', '検索対象フォルダーを選択', '选择搜索文件夹', 'खोज के लिए फ़ोल्डर चुनें', 'اختر مجلد البحث')),
  (Source: 'Informe o texto para localizar.';
   Values: ('Informe o texto para localizar.', 'Enter the text to find.', 'Introduce el texto que deseas buscar.', 'Введите текст для поиска.', 'Saisissez le texte à rechercher.', 'Geben Sie den Suchtext ein.', '検索するテキストを入力してください。', '请输入要查找的文本。', 'खोजने के लिए टेक्स्ट दर्ज करें।', 'أدخل النص للبحث عنه.')),
  (Source: 'Pasta inválida: ';
   Values: ('Pasta inválida: ', 'Invalid folder: ', 'Carpeta no válida: ', 'Недопустимая папка: ', 'Dossier non valide : ', 'Ungültiger Ordner: ', 'フォルダーが無効です: ', '文件夹无效：', 'अमान्य फ़ोल्डर: ', 'مجلد غير صالح: ')),
  (Source: 'Pesquisando...';
   Values: ('Pesquisando...', 'Searching…', 'Buscando…', 'Поиск…', 'Recherche en cours…', 'Suche läuft…', '検索中…', '正在搜索…', 'खोज जारी है…', 'جارٍ البحث…')),
  (Source: '%d ocorrência(s) encontrada(s) em %d arquivo(s) analisado(s).';
   Values: ('%d ocorrência(s) encontrada(s) em %d arquivo(s) analisado(s).', 'Found %d match(es) in %d scanned file(s).', 'Se encontraron %d coincidencias en %d archivos analizados.', 'Найдено совпадений: %d. Проверено файлов: %d.', '%d correspondance(s) dans %d fichier(s) analysé(s).', '%d Treffer in %d geprüften Dateien.', '%d 件の一致が %d 個のファイルから見つかりました。', '找到 %d 处匹配，已扫描 %d 个文件。', '%d मिलान मिले। %d फ़ाइलें जाँची गईं।', 'عُثر على %d من التطابقات بعد فحص %d من الملفات.')),
  (Source: 'Erro na pesquisa: ';
   Values: ('Erro na pesquisa: ', 'Search error: ', 'Error de búsqueda: ', 'Ошибка поиска: ', 'Erreur de recherche : ', 'Suchfehler: ', '検索エラー: ', '搜索错误：', 'खोज त्रुटि: ', 'خطأ في البحث: ')),
  (Source: 'Erro ao localizar arquivos: ';
   Values: ('Erro ao localizar arquivos: ', 'Could not search files: ', 'No se pudieron buscar archivos: ', 'Не удалось выполнить поиск по файлам: ', 'Impossible de rechercher dans les fichiers : ', 'Dateien konnten nicht durchsucht werden: ', 'ファイルを検索できませんでした: ', '无法搜索文件：', 'फ़ाइलों में खोज नहीं हो सकी: ', 'تعذر البحث في الملفات: ')),
  (Source: 'Nenhuma ocorrência encontrada para substituir.';
   Values: ('Nenhuma ocorrência encontrada para substituir.', 'No matches to replace.', 'No hay coincidencias para reemplazar.', 'Нет совпадений для замены.', 'Aucune correspondance à remplacer.', 'Keine Treffer zum Ersetzen.', '置換する一致項目がありません。', '未找到可替换的匹配项。', 'बदलने के लिए कोई मिलान नहीं मिला।', 'لم تُعثر على نتائج للاستبدال.')),
  (Source: 'Falha ao preparar substituição: ';
   Values: ('Falha ao preparar substituição: ', 'Could not prepare replacements: ', 'No se pudo preparar el reemplazo: ', 'Не удалось подготовить замену: ', 'Impossible de préparer le remplacement : ', 'Ersetzung konnte nicht vorbereitet werden: ', '置換を準備できませんでした: ', '无法准备替换：', 'बदलाव तैयार नहीं हो सके: ', 'تعذر تحضير الاستبدال: ')),
  (Source: 'Falha ao aplicar substituição: ';
   Values: ('Falha ao aplicar substituição: ', 'Could not apply replacements: ', 'No se pudo aplicar el reemplazo: ', 'Не удалось применить замену: ', 'Impossible d’appliquer le remplacement : ', 'Ersetzung konnte nicht angewendet werden: ', '置換を適用できませんでした: ', '无法应用替换：', 'बदलाव लागू नहीं हो सके: ', 'تعذر تطبيق الاستبدال: ')),
  (Source: 'Substituído: %d ocorrência(s) em %d arquivo(s).';
   Values: ('Substituído: %d ocorrência(s) em %d arquivo(s).', 'Replaced %d match(es) in %d file(s).', 'Se reemplazaron %d coincidencias en %d archivos.', 'Заменено совпадений: %d. Изменено файлов: %d.', '%d correspondance(s) remplacée(s) dans %d fichier(s).', '%d Treffer in %d Dateien ersetzt.', '%d 件の一致を %d 個のファイルで置換しました。', '已替换 %d 处匹配，涉及 %d 个文件。', '%d मिलान बदले गए। %d फ़ाइलें बदली गईं।', 'استُبدل %d من التطابقات في %d من الملفات.')),
  (Source: 'Salve ou descarte as alterações na aba antes de substituir: ';
   Values: ('Salve ou descarte as alterações na aba antes de substituir: ', 'Save or discard the tab changes before replacing: ', 'Guarda o descarta los cambios de la pestaña antes de reemplazar: ', 'Перед заменой сохраните или отмените изменения на вкладке: ', 'Enregistrez ou annulez les modifications de l’onglet avant le remplacement : ', 'Speichern oder verwerfen Sie vor dem Ersetzen die Änderungen im Tab: ', '置換の前にタブの変更を保存するか破棄してください: ', '替换前请保存或放弃选项卡中的更改：', 'बदलने से पहले टैब में किए गए बदलाव सेव करें या त्यागें: ', 'احفظ تغييرات التبويب أو تجاهلها قبل الاستبدال: ')),
  (Source: '%s - %d ocorrência(s)';
   Values: ('%s - %d ocorrência(s)', '%s - %d match(es)', '%s - %d coincidencia(s)', '%s — совпадений: %d', '%s - %d correspondance(s)', '%s - %d Treffer', '%s — %d 件の一致', '%s — %d 处匹配', '%s — %d मिलान', '%s — %d من التطابقات')),
  (Source: 'Continuar (c)';
   Values: ('Continuar (c)', 'Continue (c)', 'Continuar (c)', 'Продолжить (c)', 'Continuer (c)', 'Fortsetzen (c)', '続行 (c)', '继续 (c)', 'जारी रखें (c)', 'متابعة (c)')),
  (Source: 'Step Over (n)';
   Values: ('Avançar sem entrar (n)', 'Step Over (n)', 'Saltar llamada (n)', 'Шаг с обходом (n)', 'Pas principal (n)', 'Prozedurschritt (n)', 'ステップオーバー (n)', '单步跳过 (n)', 'अगली पंक्ति (n)', 'تخطي الاستدعاء (n)')),
  (Source: 'Step Into (s)';
   Values: ('Entrar (s)', 'Step Into (s)', 'Entrar (s)', 'Шаг с заходом (s)', 'Pas à pas détaillé (s)', 'Einzelschritt (s)', 'ステップイン (s)', '单步进入 (s)', 'फ़ंक्शन में जाएँ (s)', 'الدخول إلى الدالة (s)')),
  (Source: 'Step Out (r)';
   Values: ('Sair da função (r)', 'Step Out (r)', 'Salir de función (r)', 'Шаг с выходом (r)', 'Sortir de la fonction (r)', 'Aus Funktion (r)', 'ステップアウト (r)', '单步跳出 (r)', 'फ़ंक्शन से बाहर जाएँ (r)', 'الخروج من الدالة (r)')),
  (Source: 'Locais';
   Values: ('Locais', 'Locals', 'Locales', 'Локальные переменные', 'Variables locales', 'Lokale Variablen', 'ローカル変数', '局部变量', 'स्थानीय चर', 'المتغيرات المحلية')),
  (Source: 'Pilha';
   Values: ('Pilha', 'Stack', 'Pila', 'Стек', 'Pile', 'Aufrufliste', 'スタック', '调用栈', 'स्टैक', 'مكدس الاستدعاءات')),
  (Source: 'Parar';
   Values: ('Parar', 'Stop', 'Detener', 'Остановить', 'Arrêter', 'Stoppen', '停止', '停止', 'रोकें', 'إيقاف')),
  (Source: 'Linha BP:';
   Values: ('Linha BP:', 'Breakpoint line:', 'Línea del punto de ruptura:', 'Строка точки останова:', 'Ligne du point d’arrêt :', 'Haltepunktzeile:', 'ブレークポイントの行:', '断点行：', 'ब्रेकपॉइंट की पंक्ति:', 'سطر نقطة التوقف:')),
  (Source: 'Add BP';
   Values: ('Adicionar ponto de parada', 'Add breakpoint', 'Añadir punto', 'Добавить точку останова', 'Ajouter un point', 'Haltepunkt setzen', 'ブレークポイントを追加', '添加断点', 'ब्रेकपॉइंट जोड़ें', 'إضافة نقطة توقف')),
  (Source: 'Limpar BP';
   Values: ('Limpar BP', 'Remove breakpoint', 'Quitar punto', 'Удалить точку останова', 'Supprimer le point', 'Haltepunkt entfernen', 'ブレークポイントを削除', '移除断点', 'ब्रेकपॉइंट हटाएँ', 'إزالة نقطة توقف')),
  (Source: 'Aguardando inicio...';
   Values: ('Aguardando inicio...', 'Waiting to start…', 'Esperando el inicio…', 'Ожидание запуска…', 'En attente du démarrage…', 'Warten auf Start…', '開始待ち…', '等待启动…', 'शुरू होने की प्रतीक्षा…', 'بانتظار البدء…')),
  (Source: 'Comando pdb (ex: p minha_var, l, w, pp locals())';
   Values: ('Comando pdb (ex: p minha_var, l, w, pp locals())', 'pdb command (e.g. p my_var, l, w, pp locals())', 'Comando pdb (p. ej. p mi_var, l, w, pp locals())', 'Команда pdb (например, p my_var, l, w, pp locals())', 'Commande pdb (ex. p ma_var, l, w, pp locals())', 'pdb-Befehl (z. B. p meine_var, l, w, pp locals())', 'pdb コマンド（例: p my_var、l、w、pp locals()）', 'pdb 命令（如 p my_var、l、w、pp locals()）', 'pdb कमांड (जैसे p my_var, l, w, pp locals())', 'أمر pdb (مثل p my_var أو l أو w أو pp locals())')),
  (Source: 'Enviar';
   Values: ('Enviar', 'Send', 'Enviar', 'Отправить', 'Envoyer', 'Senden', '送信', '发送', 'भेजें', 'إرسال')),
  (Source: 'Em execução: ';
   Values: ('Em execução: ', 'Running: ', 'En ejecución: ', 'Выполняется: ', 'En cours : ', 'Wird ausgeführt: ', '実行中: ', '正在运行：', 'चल रहा है: ', 'جارٍ التنفيذ: ')),
  (Source: 'Erro ao iniciar';
   Values: ('Erro ao iniciar', 'Could not start', 'No se pudo iniciar', 'Ошибка запуска', 'Démarrage impossible', 'Start fehlgeschlagen', '開始できませんでした', '启动失败', 'शुरू नहीं हो सका', 'تعذر البدء')),
  (Source: 'Interrompido pelo usuário';
   Values: ('Interrompido pelo usuário', 'Stopped by user', 'Detenido por el usuario', 'Остановлено пользователем', 'Arrêté par l’utilisateur', 'Vom Benutzer gestoppt', 'ユーザーが停止しました', '用户已停止', 'उपयोगकर्ता ने रोका', 'أوقفه المستخدم')),
  (Source: 'Diretório:';
   Values: ('Diretório:', 'Directory:', 'Directorio:', 'Каталог:', 'Dossier :', 'Verzeichnis:', 'フォルダー:', '目录：', 'डायरेक्टरी:', 'الدليل:')),
  (Source: 'Aplicar Pasta';
   Values: ('Aplicar Pasta', 'Apply folder', 'Aplicar carpeta', 'Применить папку', 'Appliquer le dossier', 'Ordner übernehmen', 'フォルダーを適用', '应用文件夹', 'फ़ोल्डर लागू करें', 'تطبيق المجلد')),
  (Source: 'Diretório não encontrado: ';
   Values: ('Diretório não encontrado: ', 'Directory not found: ', 'Directorio no encontrado: ', 'Каталог не найден: ', 'Dossier introuvable : ', 'Verzeichnis nicht gefunden: ', 'フォルダーが見つかりません: ', '未找到目录：', 'डायरेक्टरी नहीं मिली: ', 'لم يُعثر على الدليل: ')),
  (Source: 'Gerenciador de Janelas Abertas';
   Values: ('Gerenciador de Janelas Abertas', 'Open Window Manager', 'Administrador de ventanas abiertas', 'Диспетчер открытых окон', 'Gestionnaire des fenêtres ouvertes', 'Verwaltung geöffneter Fenster', '開いているウィンドウの管理', '打开的窗口管理器', 'खुली विंडो का प्रबंधक', 'مدير النوافذ المفتوحة')),
  (Source: 'Mostrar apenas janelas visíveis';
   Values: ('Mostrar apenas janelas visíveis', 'Show visible windows only', 'Mostrar solo ventanas visibles', 'Только видимые окна', 'Afficher uniquement les fenêtres visibles', 'Nur sichtbare Fenster anzeigen', '表示中のウィンドウのみ', '仅显示可见窗口', 'केवल दिखाई देने वाली विंडो दिखाएँ', 'إظهار النوافذ المرئية فقط')),
  (Source: 'Atualizar';
   Values: ('Atualizar', 'Refresh', 'Actualizar', 'Обновить', 'Actualiser', 'Aktualisieren', '更新', '刷新', 'रीफ़्रेश करें', 'تحديث')),
  (Source: 'Título';
   Values: ('Título', 'Title', 'Título', 'Заголовок', 'Titre', 'Titel', 'タイトル', '标题', 'शीर्षक', 'العنوان')),
  (Source: 'Classe';
   Values: ('Classe', 'Class', 'Clase', 'Класс', 'Classe', 'Klasse', 'クラス', '类', 'क्लास', 'الفئة')),
  (Source: 'Estado';
   Values: ('Estado', 'Status', 'Estado', 'Состояние', 'État', 'Status', '状態', '状态', 'स्थिति', 'الحالة')),
  (Source: 'Posição / Tamanho';
   Values: ('Posição / Tamanho', 'Position / Size', 'Posición / Tamaño', 'Положение / размер', 'Position / Taille', 'Position / Größe', '位置 / サイズ', '位置 / 大小', 'स्थिति / आकार', 'الموضع / الحجم')),
  (Source: 'Trazer para Frente';
   Values: ('Trazer para Frente', 'Bring to front', 'Traer al frente', 'На передний план', 'Mettre au premier plan', 'In den Vordergrund', '最前面に移動', '置于前台', 'सामने लाएँ', 'إحضار إلى المقدمة')),
  (Source: 'Centralizar';
   Values: ('Centralizar', 'Center', 'Centrar', 'По центру', 'Centrer', 'Zentrieren', '中央に配置', '居中', 'केंद्र में रखें', 'توسيط')),
  (Source: 'Fechar Janela';
   Values: ('Fechar Janela', 'Close window', 'Cerrar ventana', 'Закрыть окно', 'Fermer la fenêtre', 'Fenster schließen', 'ウィンドウを閉じる', '关闭窗口', 'विंडो बंद करें', 'إغلاق النافذة')),
  (Source: 'Oculta';
   Values: ('Oculta', 'Hidden', 'Oculta', 'Скрытое', 'Masquée', 'Ausgeblendet', '非表示', '隐藏', 'छिपी हुई', 'مخفية')),
  (Source: 'Minimizada';
   Values: ('Minimizada', 'Minimized', 'Minimizada', 'Свёрнутое', 'Réduite', 'Minimiert', '最小化', '最小化', 'मिनिमाइज़ की गई', 'مصغّرة')),
  (Source: 'Maximizada';
   Values: ('Maximizada', 'Maximized', 'Maximizada', 'Развёрнутое', 'Agrandie', 'Maximiert', '最大化', '最大化', 'मैक्सिमाइज़ की गई', 'مكبّرة')),
  (Source: 'Visível';
   Values: ('Visível', 'Visible', 'Visible', 'Видимое', 'Visible', 'Sichtbar', '表示中', '可见', 'दृश्यमान', 'مرئي')),
  (Source: 'Ferramentas de Hash (MD5 / SHA-1 / SHA-256 / SHA-512)';
   Values: ('Ferramentas de Hash (MD5 / SHA-1 / SHA-256 / SHA-512)', 'Hash tools (MD5 / SHA-1 / SHA-256 / SHA-512)', 'Herramientas hash (MD5 / SHA-1 / SHA-256 / SHA-512)', 'Хеширование (MD5 / SHA-1 / SHA-256 / SHA-512)', 'Outils de hachage (MD5 / SHA-1 / SHA-256 / SHA-512)', 'Hash-Werkzeuge (MD5 / SHA-1 / SHA-256 / SHA-512)', 'ハッシュツール（MD5 / SHA-1 / SHA-256 / SHA-512）', '哈希工具（MD5 / SHA-1 / SHA-256 / SHA-512）', 'हैश उपकरण (MD5 / SHA-1 / SHA-256 / SHA-512)', 'أدوات التجزئة (MD5 / SHA-1 / SHA-256 / SHA-512)')),
  (Source: 'Texto para gerar hash:';
   Values: ('Texto para gerar hash:', 'Text to hash:', 'Texto para calcular el hash:', 'Текст для хеширования:', 'Texte à hacher :', 'Text für den Hash:', 'ハッシュ化するテキスト:', '待哈希的文本：', 'हैश करने के लिए टेक्स्ट:', 'النص المراد تجزئته:')),
  (Source: 'Gerar Hashes do Texto';
   Values: ('Gerar Hashes do Texto', 'Hash text', 'Calcular hash del texto', 'Хешировать текст', 'Hacher le texte', 'Text hashen', 'テキストをハッシュ化', '计算文本哈希', 'टेक्स्ट का हैश बनाएँ', 'حساب تجزئة النص')),
  (Source: 'Gerar Arquivo';
   Values: ('Gerar Arquivo', 'Hash file', 'Calcular hash del archivo', 'Хешировать файл', 'Hacher le fichier', 'Datei hashen', 'ファイルをハッシュ化', '计算文件哈希', 'फ़ाइल का हैश बनाएँ', 'حساب تجزئة الملف')),
  (Source: 'Arquivo:';
   Values: ('Arquivo:', 'File:', 'Archivo:', 'Файл:', 'Fichier :', 'Datei:', 'ファイル:', '文件：', 'फ़ाइल:', 'الملف:')),
  (Source: 'Buscar...';
   Values: ('Buscar...', 'Browse…', 'Examinar…', 'Обзор…', 'Parcourir…', 'Durchsuchen…', '参照…', '浏览…', 'ब्राउज़ करें…', 'استعراض…')),
  (Source: 'Selecione um arquivo válido.';
   Values: ('Selecione um arquivo válido.', 'Select a valid file.', 'Selecciona un archivo válido.', 'Выберите допустимый файл.', 'Sélectionnez un fichier valide.', 'Wählen Sie eine gültige Datei aus.', '有効なファイルを選択してください。', '请选择有效文件。', 'मान्य फ़ाइल चुनें।', 'اختر ملفًا صالحًا.')),
  (Source: 'Configuração do Python';
   Values: ('Configuração do Python', 'Python settings', 'Configuración de Python', 'Настройки Python', 'Paramètres Python', 'Python-Einstellungen', 'Python 設定', 'Python 设置', 'Python सेटिंग', 'إعدادات Python')),
  (Source: 'Versões Python detectadas:';
   Values: ('Versões Python detectadas:', 'Detected Python versions:', 'Versiones de Python detectadas:', 'Обнаруженные версии Python:', 'Versions Python détectées :', 'Erkannte Python-Versionen:', '検出された Python のバージョン:', '检测到的 Python 版本：', 'मिले Python संस्करण:', 'إصدارات Python المكتشفة:')),
  (Source: 'Auto Detectar';
   Values: ('Auto Detectar', 'Auto-detect', 'Detectar automáticamente', 'Автоопределение', 'Détecter automatiquement', 'Automatisch erkennen', '自動検出', '自动检测', 'स्वतः पहचानें', 'اكتشاف تلقائي')),
  (Source: 'DLL / Executável Python:';
   Values: ('DLL / Executável Python:', 'Python DLL / executable:', 'DLL / ejecutable de Python:', 'DLL / программа Python:', 'DLL / exécutable Python :', 'Python-DLL / Programmdatei:', 'Python DLL / 実行ファイル:', 'Python DLL / 可执行文件：', 'Python DLL / निष्पादन फ़ाइल:', 'ملف DLL أو ملف Python التنفيذي:')),
  (Source: 'DLL ou executável Python';
   Values: ('DLL ou executável Python', 'Python DLL or executable', 'DLL o ejecutable de Python', 'DLL или исполняемый файл Python', 'DLL ou exécutable Python', 'Python-DLL oder Programmdatei', 'Python DLL または実行ファイル', 'Python DLL 或可执行文件', 'Python DLL या निष्पादन फ़ाइल', 'ملف DLL أو ملف Python التنفيذي')),
  (Source: 'Usar componente Python do CHATGPT';
   Values: ('Usar componente Python do CHATGPT', 'Use the CHATGPT Python component', 'Usar el componente Python de CHATGPT', 'Использовать компонент Python из CHATGPT', 'Utiliser le composant Python de CHATGPT', 'CHATGPT-Python-Komponente verwenden', 'CHATGPT の Python コンポーネントを使用', '使用 CHATGPT 的 Python 组件', 'CHATGPT का Python घटक उपयोग करें', 'استخدام مكوّن Python الخاص بـ CHATGPT')),
  (Source: 'Testar Python';
   Values: ('Testar Python', 'Test Python', 'Probar Python', 'Проверить Python', 'Tester Python', 'Python testen', 'Python をテスト', '测试 Python', 'Python जाँचें', 'اختبار Python')),
  (Source: 'Nenhuma instalação Python foi encontrada automaticamente no sistema.';
   Values: ('Nenhuma instalação Python foi encontrada automaticamente no sistema.', 'No Python installation could be detected.', 'No se detectó ninguna instalación de Python.', 'Установленный Python не обнаружен.', 'Aucune installation de Python n’a été détectée.', 'Es wurde keine Python-Installation erkannt.', 'Python のインストールが検出されませんでした。', '未检测到已安装的 Python。', 'कोई Python इंस्टॉलेशन नहीं मिला।', 'لم يتم اكتشاف أي تثبيت لـ Python.')),
  (Source: 'Sucesso!';
   Values: ('Sucesso!', 'Success!', '¡Correcto!', 'Успешно!', 'Réussi !', 'Erfolgreich!', '成功しました。', '成功！', 'सफल!', 'تم بنجاح!')),
  (Source: 'Erro: ';
   Values: ('Erro: ', 'Error: ', 'Error: ', 'Ошибка: ', 'Erreur : ', 'Fehler: ', 'エラー: ', '错误：', 'त्रुटि: ', 'خطأ: ')),
  (Source: 'Stress Web API Studio';
   Values: ('Stress Web API Studio', 'Web API Load Tester', 'Prueba de carga de API web', 'Нагрузочный тест веб-API', 'Test de charge d’API web', 'Lasttest für Web-APIs', 'Web API 負荷テスト', 'Web API 负载测试', 'वेब API लोड परीक्षण', 'اختبار حمل واجهة API')),
  (Source: 'Enviar (1x)';
   Values: ('Enviar (1x)', 'Send once', 'Enviar una vez', 'Отправить один раз', 'Envoyer une fois', 'Einmal senden', '1 回送信', '发送一次', 'एक बार भेजें', 'إرسال مرة واحدة')),
  (Source: 'Iniciar Stress';
   Values: ('Iniciar Stress', 'Start load test', 'Iniciar prueba de carga', 'Запустить нагрузочный тест', 'Démarrer le test de charge', 'Lasttest starten', '負荷テストを開始', '开始负载测试', 'लोड परीक्षण शुरू करें', 'بدء اختبار الحمل')),
  (Source: 'Parar Stress';
   Values: ('Parar Stress', 'Stop load test', 'Detener prueba de carga', 'Остановить нагрузочный тест', 'Arrêter le test de charge', 'Lasttest stoppen', '負荷テストを停止', '停止负载测试', 'लोड परीक्षण रोकें', 'إيقاف اختبار الحمل')),
  (Source: 'Zerar';
   Values: ('Zerar', 'Reset', 'Restablecer', 'Сбросить', 'Réinitialiser', 'Zurücksetzen', 'リセット', '重置', 'रीसेट करें', 'إعادة ضبط')),
  (Source: 'Pronto';
   Values: ('Pronto', 'Ready', 'Listo', 'Готово', 'Prêt', 'Bereit', '準備完了', '就绪', 'तैयार', 'جاهز')),
  (Source: 'Monitoramento & Stress';
   Values: ('Monitoramento & Stress', 'Monitoring & load test', 'Monitoreo y carga', 'Мониторинг и нагрузка', 'Suivi et test de charge', 'Überwachung und Lasttest', '監視と負荷テスト', '监控与负载测试', 'निगरानी और लोड परीक्षण', 'المراقبة واختبار الحمل')),
  (Source: 'Log de Eventos';
   Values: ('Log de Eventos', 'Event log', 'Registro de eventos', 'Журнал событий', 'Journal des événements', 'Ereignisprotokoll', 'イベントログ', '事件日志', 'इवेंट लॉग', 'سجل الأحداث')),
  (Source: 'Payload (JSON)';
   Values: ('Payload (JSON)', 'Request body (JSON)', 'Cuerpo de la solicitud (JSON)', 'Тело запроса (JSON)', 'Corps de la requête (JSON)', 'Anfrageinhalt (JSON)', 'リクエスト本文（JSON）', '请求正文（JSON）', 'अनुरोध का मुख्य भाग (JSON)', 'نص الطلب (JSON)')),
  (Source: 'Última Resposta';
   Values: ('Última Resposta', 'Last response', 'Última respuesta', 'Последний ответ', 'Dernière réponse', 'Letzte Antwort', '最新の応答', '最近的响应', 'आखिरी जवाब', 'آخر استجابة')),
  (Source: 'Configurações';
   Values: ('Configurações', 'Settings', 'Configuración', 'Настройки', 'Paramètres', 'Einstellungen', '設定', '设置', 'सेटिंग', 'الإعدادات')),
  (Source: 'Intervalo (ms):';
   Values: ('Intervalo (ms):', 'Interval (ms):', 'Intervalo (ms):', 'Интервал (мс):', 'Intervalle (ms) :', 'Intervall (ms):', '間隔（ミリ秒）:', '间隔（毫秒）：', 'अंतराल (ms):', 'الفاصل (مللي ثانية):')),
  (Source: 'Limite req. (0 = cont.):';
   Values: ('Limite req. (0 = cont.):', 'Request limit (0 = continuous):', 'Límite de solicitudes (0 = continuo):', 'Лимит запросов (0 = без лимита):', 'Limite de requêtes (0 = continu) :', 'Anfragelimit (0 = fortlaufend):', 'リクエスト上限（0 = 無制限）:', '请求上限（0 = 不限）：', 'अनुरोध सीमा (0 = असीमित):', 'حد الطلبات (0 = بلا حد):')),
  (Source: 'Hora';
   Values: ('Hora', 'Time', 'Hora', 'Время', 'Heure', 'Zeit', '時刻', '时间', 'समय', 'الوقت')),
  (Source: 'Verbo';
   Values: ('Verbo', 'Method', 'Método', 'Метод', 'Méthode', 'Methode', 'メソッド', '方法', 'मेथड', 'الطريقة')),
  (Source: 'Latência';
   Values: ('Latência', 'Latency', 'Latencia', 'Задержка', 'Latence', 'Latenz', '遅延', '延迟', 'विलंब', 'زمن الاستجابة')),
  (Source: 'Resultado';
   Values: ('Resultado', 'Result', 'Resultado', 'Результат', 'Résultat', 'Ergebnis', '結果', '结果', 'नतीजा', 'النتيجة')),
  (Source: 'Formatar JSON';
   Values: ('Formatar JSON', 'Format JSON', 'Formatear JSON', 'Форматировать JSON', 'Formater le JSON', 'JSON formatieren', 'JSON を整形', '格式化 JSON', 'JSON फ़ॉर्मैट करें', 'تنسيق JSON')),
  (Source: 'Nenhuma resposta recebida ainda.';
   Values: ('Nenhuma resposta recebida ainda.', 'No response received yet.', 'Aún no se ha recibido respuesta.', 'Ответ ещё не получен.', 'Aucune réponse reçue pour le moment.', 'Noch keine Antwort empfangen.', 'まだ応答がありません。', '尚未收到响应。', 'अभी कोई जवाब नहीं मिला।', 'لم تُستلم أي استجابة بعد.')),
  (Source: 'Copiar Resposta';
   Values: ('Copiar Resposta', 'Copy response', 'Copiar respuesta', 'Копировать ответ', 'Copier la réponse', 'Antwort kopieren', '応答をコピー', '复制响应', 'जवाब कॉपी करें', 'نسخ الاستجابة')),
  (Source: 'Limpar Log';
   Values: ('Limpar Log', 'Clear log', 'Vaciar registro', 'Очистить журнал', 'Effacer le journal', 'Protokoll leeren', 'ログを消去', '清空日志', 'लॉग साफ़ करें', 'مسح السجل')),
  (Source: 'Copiar Log';
   Values: ('Copiar Log', 'Copy log', 'Copiar registro', 'Копировать журнал', 'Copier le journal', 'Protokoll kopieren', 'ログをコピー', '复制日志', 'लॉग कॉपी करें', 'نسخ السجل')),
  (Source: 'Porta (opcional):';
   Values: ('Porta (opcional):', 'Port (optional):', 'Puerto (opcional):', 'Порт (необязательно):', 'Port (facultatif) :', 'Port (optional):', 'ポート（省略可）:', '端口（可选）：', 'पोर्ट (वैकल्पिक):', 'المنفذ (اختياري):')),
  (Source: 'Parâmetros Inline / Query String:';
   Values: ('Parâmetros Inline / Query String:', 'Query parameters:', 'Parámetros de consulta:', 'Параметры запроса:', 'Paramètres de requête :', 'Abfrageparameter:', 'クエリパラメーター:', '查询参数：', 'क्वेरी पैरामीटर:', 'معلمات الاستعلام:')),
  (Source: 'Timeout HTTP (ms):';
   Values: ('Timeout HTTP (ms):', 'HTTP timeout (ms):', 'Tiempo de espera HTTP (ms):', 'Тайм-аут HTTP (мс):', 'Délai HTTP (ms) :', 'HTTP-Zeitlimit (ms):', 'HTTP タイムアウト（ミリ秒）:', 'HTTP 超时（毫秒）：', 'HTTP टाइमआउट (ms):', 'مهلة HTTP (مللي ثانية):')),
  (Source: 'Headers HTTP customizados (um por linha — Chave: Valor):';
   Values: ('Headers HTTP customizados (um por linha — Chave: Valor):', 'Custom HTTP headers (one per line — Key: Value):', 'Encabezados HTTP personalizados (uno por línea — Clave: valor):', 'Пользовательские заголовки HTTP (по одному на строку — ключ: значение):', 'En-têtes HTTP personnalisés (un par ligne — clé : valeur) :', 'Eigene HTTP-Header (einer pro Zeile — Schlüssel: Wert):', 'カスタム HTTP ヘッダー（1 行に 1 件 — キー: 値）:', '自定义 HTTP 标头（每行一个：键：值）：', 'कस्टम HTTP हेडर (हर पंक्ति में एक — कुंजी: मान):', 'رؤوس HTTP مخصصة (واحد في كل سطر — مفتاح: قيمة):')),
  (Source: 'ENVIADAS';
   Values: ('ENVIADAS', 'SENT', 'ENVIADAS', 'ОТПРАВЛЕНО', 'ENVOYÉES', 'GESENDET', '送信', '已发送', 'भेजे गए', 'المرسلة')),
  (Source: 'SUCESSO';
   Values: ('SUCESSO', 'SUCCESS', 'ÉXITOS', 'УСПЕШНО', 'RÉUSSITES', 'ERFOLGE', '成功', '成功', 'सफल', 'الناجحة')),
  (Source: 'FALHAS';
   Values: ('FALHAS', 'FAILURES', 'FALLOS', 'ОШИБКИ', 'ÉCHECS', 'FEHLER', '失敗', '失败', 'विफल', 'الفاشلة')),
  (Source: 'RETORNOS';
   Values: ('RETORNOS', 'RESPONSES', 'RESPUESTAS', 'ОТВЕТЫ', 'RÉPONSES', 'ANTWORTEN', '応答', '响应', 'जवाब', 'الاستجابات')),
  (Source: 'LATÊNCIA (MS)';
   Values: ('LATÊNCIA (MS)', 'LATENCY (MS)', 'LATENCIA (MS)', 'ЗАДЕРЖКА (МС)', 'LATENCE (MS)', 'LATENZ (MS)', '遅延 (MS)', '延迟（毫秒）', 'विलंब (MS)', 'زمن الاستجابة (مللي ثانية)')),
  (Source: 'TAXA / INTERVALO';
   Values: ('TAXA / INTERVALO', 'RATE / INTERVAL', 'TASA / INTERVALO', 'ЧАСТОТА / ИНТЕРВАЛ', 'DÉBIT / INTERVALLE', 'RATE / INTERVALL', 'レート / 間隔', '速率 / 间隔', 'दर / अंतराल', 'المعدل / الفاصل')),
  (Source: '%.1f%% de taxa';
   Values: ('%.1f%% de taxa', '%.1f%% success', '%.1f%% de éxito', '%.1f%% успешно', '%.1f%% de réussite', '%.1f%% erfolgreich', '成功率 %.1f%%', '成功率 %.1f%%', '%.1f%% सफल', 'نجح %.1f%%')),
  (Source: 'média %.0f | min %d | max %d';
   Values: ('média %.0f | min %d | max %d', 'avg %.0f | min %d | max %d', 'media %.0f | mín %d | máx %d', 'среднее %.0f | мин. %d | макс. %d', 'moy. %.0f | min %d | max %d', 'Mittel %.0f | Min %d | Max %d', '平均 %.0f | 最小 %d | 最大 %d', '平均 %.0f | 最小 %d | 最大 %d', 'औसत %.0f | न्यूनतम %d | अधिकतम %d', 'المتوسط %.0f | الأدنى %d | الأعلى %d')),
  (Source: 'aguardando envio';
   Values: ('aguardando envio', 'waiting to send', 'esperando el envío', 'ожидание отправки', 'en attente d’envoi', 'bereit zum Senden', '送信待ち', '等待发送', 'भेजने की प्रतीक्षा', 'بانتظار الإرسال')),
  (Source: 'intervalo %d ms';
   Values: ('intervalo %d ms', 'interval %d ms', 'intervalo %d ms', 'интервал %d мс', 'intervalle %d ms', 'Intervall %d ms', '間隔 %d ミリ秒', '间隔 %d 毫秒', 'अंतराल %d ms', 'الفاصل %d مللي ثانية')),
  (Source: 'Executando...';
   Values: ('Executando...', 'Running…', 'En ejecución…', 'Выполняется…', 'En cours…', 'Wird ausgeführt…', '実行中…', '正在运行…', 'चल रहा है…', 'جارٍ التنفيذ…')),
  (Source: 'Erro';
   Values: ('Erro', 'Error', 'Error', 'Ошибка', 'Erreur', 'Fehler', 'エラー', '错误', 'त्रुटि', 'خطأ')),
  (Source: 'JSON inválido';
   Values: ('JSON inválido', 'Invalid JSON', 'JSON no válido', 'Недопустимый JSON', 'JSON non valide', 'Ungültiges JSON', '無効な JSON', '无效的 JSON', 'अमान्य JSON', 'JSON غير صالح')),
  (Source: 'Resposta não é JSON válido';
   Values: ('Resposta não é JSON válido', 'The response is not valid JSON', 'La respuesta no es JSON válido', 'Ответ не является допустимым JSON', 'La réponse n’est pas un JSON valide', 'Die Antwort ist kein gültiges JSON', '応答は有効な JSON ではありません', '响应不是有效的 JSON', 'जवाब मान्य JSON नहीं है', 'الاستجابة ليست JSON صالحًا')),
  (Source: 'Cancelado';
   Values: ('Cancelado', 'Cancelled', 'Cancelado', 'Отменено', 'Annulé', 'Abgebrochen', 'キャンセル済み', '已取消', 'रद्द', 'أُلغي')),
  (Source: '+ Pasta';
   Values: ('+ Pasta', '+ Folder', '+ Carpeta', '+ Папка', '+ Dossier', '+ Ordner', '+ フォルダー', '+ 文件夹', '+ फ़ोल्डर', '+ مجلد')),
  (Source: '+ Arquivo';
   Values: ('+ Arquivo', '+ File', '+ Archivo', '+ Файл', '+ Fichier', '+ Datei', '+ ファイル', '+ 文件', '+ फ़ाइल', '+ ملف')),
  (Source: 'Renomear';
   Values: ('Renomear', 'Rename', 'Cambiar nombre', 'Переименовать', 'Renommer', 'Umbenennen', '名前を変更', '重命名', 'नाम बदलें', 'إعادة التسمية')),
  (Source: 'Copiar Caminho';
   Values: ('Copiar Caminho', 'Copy path', 'Copiar ruta', 'Копировать путь', 'Copier le chemin', 'Pfad kopieren', 'パスをコピー', '复制路径', 'पथ कॉपी करें', 'نسخ المسار')),
  (Source: 'Excluir';
   Values: ('Excluir', 'Delete', 'Eliminar', 'Удалить', 'Supprimer', 'Löschen', '削除', '删除', 'मिटाएँ', 'حذف')),
  (Source: 'Classificar Pasta';
   Values: ('Classificar Pasta', 'Classify folder', 'Clasificar carpeta', 'Классифицировать папку', 'Classer le dossier', 'Ordner klassifizieren', 'フォルダーを分類', '分类文件夹', 'फ़ोल्डर वर्गीकृत करें', 'تصنيف المجلد')),
  (Source: 'Analisar Conteúdo';
   Values: ('Analisar Conteúdo', 'Analyze contents', 'Analizar contenido', 'Анализировать содержимое', 'Analyser le contenu', 'Inhalt analysieren', '内容を分析', '分析内容', 'सामग्री का विश्लेषण करें', 'تحليل المحتوى')),
  (Source: 'Classificação & Análise';
   Values: ('Classificação & Análise', 'Classification & analysis', 'Clasificación y análisis', 'Классификация и анализ', 'Classification et analyse', 'Klassifizierung und Analyse', '分類と分析', '分类与分析', 'वर्गीकरण और विश्लेषण', 'التصنيف والتحليل')),
  (Source: 'Categoria:';
   Values: ('Categoria:', 'Category:', 'Categoría:', 'Категория:', 'Catégorie :', 'Kategorie:', 'カテゴリ:', '类别：', 'श्रेणी:', 'الفئة:')),
  (Source: 'Categoria';
   Values: ('Categoria', 'Category', 'Categoría', 'Категория', 'Catégorie', 'Kategorie', 'カテゴリ', '类别', 'श्रेणी', 'الفئة')),
  (Source: 'Todas';
   Values: ('Todas', 'All', 'Todas', 'Все', 'Toutes', 'Alle', 'すべて', '全部', 'सभी', 'الكل')),
  (Source: 'Código-Fonte';
   Values: ('Código-Fonte', 'Source code', 'Código fuente', 'Исходный код', 'Code source', 'Quellcode', 'ソースコード', '源代码', 'सोर्स कोड', 'الشيفرة المصدرية')),
  (Source: 'Dados/Config';
   Values: ('Dados/Config', 'Data/config', 'Datos/configuración', 'Данные/настройки', 'Données/configuration', 'Daten/Konfiguration', 'データ/設定', '数据/配置', 'डेटा/कॉन्फ़िगरेशन', 'بيانات/إعدادات')),
  (Source: 'Documento';
   Values: ('Documento', 'Document', 'Documento', 'Документ', 'Document', 'Dokument', '文書', '文档', 'दस्तावेज़', 'مستند')),
  (Source: 'Imagem';
   Values: ('Imagem', 'Image', 'Imagen', 'Изображение', 'Image', 'Bild', '画像', '图像', 'छवि', 'صورة')),
  (Source: 'Compactado';
   Values: ('Compactado', 'Archive', 'Archivo comprimido', 'Архив', 'Archive', 'Archiv', 'アーカイブ', '压缩文件', 'आर्काइव', 'أرشيف')),
  (Source: 'Binário/Executável';
   Values: ('Binário/Executável', 'Binary/executable', 'Binario/ejecutable', 'Двоичный/исполняемый', 'Binaire/exécutable', 'Binärdatei/Programm', 'バイナリ/実行ファイル', '二进制/可执行文件', 'बाइनरी/निष्पादन फ़ाइल', 'ثنائي/تنفيذي')),
  (Source: 'Outros';
   Values: ('Outros', 'Other', 'Otros', 'Прочие', 'Autres', 'Sonstige', 'その他', '其他', 'अन्य', 'أخرى')),
  (Source: 'Clique em "Classificar Pasta" para analisar e classificar os arquivos.';
   Values: ('Clique em "Classificar Pasta" para analisar e classificar os arquivos.', 'Select Classify folder to analyze and classify files.', 'Selecciona Clasificar carpeta para analizar y clasificar los archivos.', 'Выберите «Классифицировать папку» для анализа и классификации файлов.', 'Sélectionnez Classer le dossier pour analyser et classer les fichiers.', 'Wählen Sie Ordner klassifizieren, um Dateien zu analysieren und zu klassifizieren.', '「フォルダーを分類」を選択してファイルを分析・分類します。', '选择“分类文件夹”以分析和分类文件。', 'फ़ाइलों के विश्लेषण और वर्गीकरण के लिए फ़ोल्डर वर्गीकृत करें चुनें।', 'اختر «تصنيف المجلد» لتحليل الملفات وتصنيفها.')),
  (Source: 'Extensão';
   Values: ('Extensão', 'Extension', 'Extensión', 'Расширение', 'Extension', 'Erweiterung', '拡張子', '扩展名', 'एक्सटेंशन', 'الامتداد')),
  (Source: 'Tipo / Linguagem';
   Values: ('Tipo / Linguagem', 'Type / Language', 'Tipo / Lenguaje', 'Тип / язык', 'Type / Langage', 'Typ / Sprache', '種類 / 言語', '类型 / 语言', 'प्रकार / भाषा', 'النوع / اللغة')),
  (Source: 'Tamanho';
   Values: ('Tamanho', 'Size', 'Tamaño', 'Размер', 'Taille', 'Größe', 'サイズ', '大小', 'आकार', 'الحجم')),
  (Source: 'Linhas';
   Values: ('Linhas', 'Lines', 'Líneas', 'Строки', 'Lignes', 'Zeilen', '行数', '行数', 'पंक्तियाँ', 'الأسطر')),
  (Source: 'Caminho';
   Values: ('Caminho', 'Path', 'Ruta', 'Путь', 'Chemin', 'Pfad', 'パス', '路径', 'पथ', 'المسار')),
  (Source: '%d de %d arquivo(s) exibido(s) | Total: %.1f KB';
   Values: ('%d de %d arquivo(s) exibido(s) | Total: %.1f KB', 'Showing %d of %d file(s) | Total: %.1f KB', 'Se muestran %d de %d archivos | Total: %.1f KB', 'Показано %d из %d файлов | Всего: %.1f КБ', '%d fichier(s) sur %d affiché(s) | Total : %.1f Ko', '%d von %d Dateien angezeigt | Gesamt: %.1f KB', '%d / %d ファイルを表示 | 合計: %.1f KB', '显示 %d 个文件，共 %d 个 | 合计：%.1f KB', '%d / %d फ़ाइलें दिख रही हैं | कुल: %.1f KB', 'عرض %d من أصل %d من الملفات | الإجمالي: %.1f كيلوبايت')),
  (Source: 'Novo Arquivo';
   Values: ('Novo Arquivo', 'New file', 'Nuevo archivo', 'Новый файл', 'Nouveau fichier', 'Neue Datei', '新規ファイル', '新建文件', 'नई फ़ाइल', 'ملف جديد')),
  (Source: 'Nome do arquivo:';
   Values: ('Nome do arquivo:', 'Filename:', 'Nombre de archivo:', 'Имя файла:', 'Nom du fichier :', 'Dateiname:', 'ファイル名:', '文件名：', 'फ़ाइल का नाम:', 'اسم الملف:')),
  (Source: 'Informe um nome de arquivo válido, sem caminho.';
   Values: ('Informe um nome de arquivo válido, sem caminho.', 'Enter a valid filename without a path.', 'Introduce un nombre de archivo válido sin ruta.', 'Введите допустимое имя файла без пути.', 'Saisissez un nom de fichier valide sans chemin.', 'Geben Sie einen gültigen Dateinamen ohne Pfad ein.', 'パスを含まない有効なファイル名を入力してください。', '请输入不含路径的有效文件名。', 'बिना पथ वाला मान्य फ़ाइल नाम दर्ज करें।', 'أدخل اسم ملف صالحًا دون مسار.')),
  (Source: 'Arquivo já existe: ';
   Values: ('Arquivo já existe: ', 'File already exists: ', 'El archivo ya existe: ', 'Файл уже существует: ', 'Le fichier existe déjà : ', 'Datei existiert bereits: ', 'ファイルは既に存在します: ', '文件已存在：', 'फ़ाइल पहले से मौजूद है: ', 'الملف موجود بالفعل: ')),
  (Source: 'Não foi possível criar o arquivo: ';
   Values: ('Não foi possível criar o arquivo: ', 'Could not create file: ', 'No se pudo crear el archivo: ', 'Не удалось создать файл: ', 'Impossible de créer le fichier : ', 'Datei konnte nicht erstellt werden: ', 'ファイルを作成できませんでした: ', '无法创建文件：', 'फ़ाइल बन नहीं सकी: ', 'تعذر إنشاء الملف: ')),
  (Source: 'Selecione um arquivo ou pasta para renomear.';
   Values: ('Selecione um arquivo ou pasta para renomear.', 'Select a file or folder to rename.', 'Selecciona un archivo o carpeta para cambiarle el nombre.', 'Выберите файл или папку для переименования.', 'Sélectionnez un fichier ou un dossier à renommer.', 'Wählen Sie eine Datei oder einen Ordner zum Umbenennen.', '名前を変更するファイルまたはフォルダーを選択してください。', '请选择要重命名的文件或文件夹。', 'नाम बदलने के लिए फ़ाइल या फ़ोल्डर चुनें।', 'اختر ملفًا أو مجلدًا لإعادة التسمية.')),
  (Source: 'Novo nome:';
   Values: ('Novo nome:', 'New name:', 'Nuevo nombre:', 'Новое имя:', 'Nouveau nom :', 'Neuer Name:', '新しい名前:', '新名称：', 'नया नाम:', 'الاسم الجديد:')),
  (Source: 'Informe um nome válido, sem caminho.';
   Values: ('Informe um nome válido, sem caminho.', 'Enter a valid name without a path.', 'Introduce un nombre válido sin ruta.', 'Введите допустимое имя без пути.', 'Saisissez un nom valide sans chemin.', 'Geben Sie einen gültigen Namen ohne Pfad ein.', 'パスを含まない有効な名前を入力してください。', '请输入不含路径的有效名称。', 'बिना पथ वाला मान्य नाम दर्ज करें।', 'أدخل اسمًا صالحًا دون مسار.')),
  (Source: 'Já existe um arquivo ou pasta com esse nome: ';
   Values: ('Já existe um arquivo ou pasta com esse nome: ', 'A file or folder already has that name: ', 'Ya existe un archivo o carpeta con ese nombre: ', 'Файл или папка с таким именем уже существует: ', 'Un fichier ou un dossier porte déjà ce nom : ', 'Eine Datei oder ein Ordner hat bereits diesen Namen: ', '同じ名前のファイルまたはフォルダーがあります: ', '同名文件或文件夹已存在：', 'इस नाम की फ़ाइल या फ़ोल्डर पहले से है: ', 'يوجد ملف أو مجلد بهذا الاسم: ')),
  (Source: 'Não foi possível renomear para: ';
   Values: ('Não foi possível renomear para: ', 'Could not rename to: ', 'No se pudo cambiar el nombre a: ', 'Не удалось переименовать в: ', 'Impossible de renommer en : ', 'Umbenennen fehlgeschlagen: ', '次の名前に変更できませんでした: ', '无法重命名为：', 'यह नाम नहीं रखा जा सका: ', 'تعذرت إعادة التسمية إلى: ')),
  (Source: 'Caminho copiado: ';
   Values: ('Caminho copiado: ', 'Path copied: ', 'Ruta copiada: ', 'Путь скопирован: ', 'Chemin copié : ', 'Pfad kopiert: ', 'パスをコピーしました: ', '已复制路径：', 'पथ कॉपी हुआ: ', 'تم نسخ المسار: ')),
  (Source: 'Selecione um arquivo na lista para analisar o conteúdo.';
   Values: ('Selecione um arquivo na lista para analisar o conteúdo.', 'Select a file in the list to analyze its contents.', 'Selecciona un archivo de la lista para analizar su contenido.', 'Выберите файл в списке для анализа его содержимого.', 'Sélectionnez un fichier dans la liste pour analyser son contenu.', 'Wählen Sie in der Liste eine Datei zur Inhaltsanalyse aus.', '一覧から内容を分析するファイルを選択してください。', '请从列表中选择要分析内容的文件。', 'सामग्री के विश्लेषण के लिए सूची से फ़ाइल चुनें।', 'اختر ملفًا من القائمة لتحليل محتواه.')),
  (Source: '=== Análise de Conteúdo ===';
   Values: ('=== Análise de Conteúdo ===', '=== Content analysis ===', '=== Análisis de contenido ===', '=== Анализ содержимого ===', '=== Analyse du contenu ===', '=== Inhaltsanalyse ===', '=== 内容分析 ===', '=== 内容分析 ===', '=== सामग्री विश्लेषण ===', '=== تحليل المحتوى ===')),
  (Source: '--- Prévia ---';
   Values: ('--- Prévia ---', '--- Preview ---', '--- Vista previa ---', '--- Предпросмотр ---', '--- Aperçu ---', '--- Vorschau ---', '--- プレビュー ---', '--- 预览 ---', '--- पूर्वावलोकन ---', '--- معاينة ---')),
  (Source: 'A prévia está disponível para arquivos de texto simples.';
   Values: ('A prévia está disponível para arquivos de texto simples.', 'Preview is available for plain-text files.', 'La vista previa está disponible para archivos de texto plano.', 'Предпросмотр доступен для обычных текстовых файлов.', 'L’aperçu est disponible pour les fichiers texte brut.', 'Die Vorschau ist für Klartextdateien verfügbar.', 'プレビューはプレーンテキストファイルで利用できます。', '纯文本文件支持预览。', 'पूर्वावलोकन सादे टेक्स्ट फ़ाइलों के लिए उपलब्ध है।', 'المعاينة متاحة للملفات النصية البسيطة.')),
  (Source: 'A prévia de texto está limitada a arquivos de até 512 KB.';
   Values: ('A prévia de texto está limitada a arquivos de até 512 KB.', 'Text preview is limited to files up to 512 KB.', 'La vista previa de texto se limita a archivos de hasta 512 KB.', 'Предпросмотр доступен для файлов до 512 КБ.', 'L’aperçu est limité aux fichiers jusqu’à 512 Ko.', 'Die Textvorschau ist auf Dateien bis 512 KB beschränkt.', 'テキストプレビューは 512 KB 以下のファイルに限ります。', '仅可预览不超过 512 KB 的文本文件。', 'टेक्स्ट पूर्वावलोकन 512 KB तक की फ़ाइलों के लिए है।', 'تقتصر معاينة النص على الملفات حتى 512 كيلوبايت.')),
  (Source: 'Total de linhas: ';
   Values: ('Total de linhas: ', 'Total lines: ', 'Total de líneas: ', 'Всего строк: ', 'Nombre de lignes : ', 'Zeilen insgesamt: ', '総行数: ', '总行数：', 'कुल पंक्तियाँ: ', 'إجمالي الأسطر: ')),
  (Source: 'Sem extensão';
   Values: ('Sem extensão', 'No extension', 'Sin extensión', 'Без расширения', 'Sans extension', 'Ohne Erweiterung', '拡張子なし', '无扩展名', 'बिना एक्सटेंशन', 'بلا امتداد')),
  (Source: 'Diagnóstico Python';
   Values: ('Diagnóstico Python', 'Python diagnostics', 'Diagnóstico de Python', 'Диагностика Python', 'Diagnostic Python', 'Python-Diagnose', 'Python 診断', 'Python 诊断', 'Python निदान', 'تشخيص Python')),
  (Source: 'Interface em ';
   Values: ('Interface em ', 'Interface in ', 'Interfaz en ', 'Язык интерфейса: ', 'Interface en ', 'Oberfläche auf ', '表示言語: ', '界面语言：', 'इंटरफ़ेस भाषा: ', 'لغة الواجهة: ')),
  (Source: 'Fechar';
   Values: ('Fechar', 'Close', 'Cerrar', 'Закрыть', 'Fermer', 'Schließen', '閉じる', '关闭', 'बंद करें', 'إغلاق')),
  (Source: 'Copiar';
   Values: ('Copiar', 'Copy', 'Copiar', 'Копировать', 'Copier', 'Kopieren', 'コピー', '复制', 'कॉपी करें', 'نسخ')),
  (Source: 'Limpar';
   Values: ('Limpar', 'Clear', 'Limpiar', 'Очистить', 'Effacer', 'Leeren', '消去', '清空', 'साफ़ करें', 'مسح')),
  (Source: 'Banco de Dados';
   Values: ('Banco de Dados', 'Database', 'Base de datos', 'База данных', 'Base de données', 'Datenbank', 'データベース', '数据库', 'डेटाबेस', 'قاعدة البيانات')),
  (Source: 'Prompt CMD';
   Values: ('Prompt CMD', 'Command prompt', 'Símbolo del sistema', 'Командная строка', 'Invite de commandes', 'Eingabeaufforderung', 'コマンドプロンプト', '命令提示符', 'कमांड प्रॉम्प्ट', 'موجّه الأوامر')),
  (Source: 'Selecionar';
   Values: ('Selecionar', 'Select', 'Seleccionar', 'Выбрать', 'Sélectionner', 'Auswählen', '選択', '选择', 'चुनें', 'تحديد')),
  (Source: 'Selecionar Tudo';
   Values: ('Selecionar Tudo', 'Select all', 'Seleccionar todo', 'Выбрать всё', 'Tout sélectionner', 'Alles auswählen', 'すべて選択', '全选', 'सभी चुनें', 'تحديد الكل')),
  (Source: 'Selecionar Comando';
   Values: ('Selecionar Comando', 'Select command', 'Seleccionar comando', 'Выбрать команду', 'Sélectionner la commande', 'Befehl auswählen', 'コマンドを選択', '选择命令', 'कमांड चुनें', 'تحديد الأمر')),
  (Source: 'Selecionar Bloco';
   Values: ('Selecionar Bloco', 'Select block', 'Seleccionar bloque', 'Выбрать блок', 'Sélectionner le bloc', 'Block auswählen', 'ブロックを選択', '选择块', 'ब्लॉक चुनें', 'تحديد الكتلة')),
  (Source: 'Localizar';
   Values: ('Localizar', 'Find', 'Buscar', 'Найти', 'Rechercher', 'Suchen', '検索', '查找', 'खोजें', 'بحث')),
  (Source: 'Substituir';
   Values: ('Substituir', 'Replace', 'Reemplazar', 'Заменить', 'Remplacer', 'Ersetzen', '置換', '替换', 'बदलें', 'استبدال')),
  (Source: 'Instalar';
   Values: ('Instalar', 'Install', 'Instalar', 'Установить', 'Installer', 'Installieren', 'インストール', '安装', 'इंस्टॉल करें', 'تثبيت')),
  (Source: 'Salvar Projeto';
   Values: ('Salvar Projeto', 'Save project', 'Guardar proyecto', 'Сохранить проект', 'Enregistrer le projet', 'Projekt speichern', 'プロジェクトを保存', '保存项目', 'प्रोजेक्ट सेव करें', 'حفظ المشروع')),
  (Source: 'Visualizador de Log';
   Values: ('Visualizador de Log', 'Log viewer', 'Visor de registros', 'Просмотр журнала', 'Visionneuse de journaux', 'Protokollanzeige', 'ログビューアー', '日志查看器', 'लॉग व्यूअर', 'عارض السجل')),
  (Source: 'Validar JSON';
   Values: ('Validar JSON', 'Validate JSON', 'Validar JSON', 'Проверить JSON', 'Valider le JSON', 'JSON prüfen', 'JSON を検証', '验证 JSON', 'JSON सत्यापित करें', 'التحقق من JSON')),
  (Source: 'Testar componente Python';
   Values: ('Testar componente Python', 'Test Python component', 'Probar componente Python', 'Проверить компонент Python', 'Tester le composant Python', 'Python-Komponente testen', 'Python コンポーネントをテスト', '测试 Python 组件', 'Python घटक जाँचें', 'اختبار مكوّن Python')),
  (Source: 'Selecione o modo de execução do Python.';
   Values: ('Selecione o modo de execução do Python.', 'Select how to run Python.', 'Selecciona el modo de ejecución de Python.', 'Выберите режим запуска Python.', 'Sélectionnez le mode d’exécution de Python.', 'Wählen Sie den Python-Ausführungsmodus.', 'Python の実行モードを選択してください。', '请选择 Python 执行模式。', 'Python चलाने का तरीका चुनें।', 'اختر طريقة تشغيل Python.')),
  (Source: 'Informe a DLL do Python ou o executável python/python3.';
   Values: ('Informe a DLL do Python ou o executável python/python3.', 'Enter the Python DLL or the python/python3 executable.', 'Indica la DLL de Python o el ejecutable python/python3.', 'Укажите DLL Python или исполняемый файл python/python3.', 'Indiquez la DLL Python ou l’exécutable python/python3.', 'Geben Sie die Python-DLL oder die Programmdatei python/python3 an.', 'Python DLL または python/python3 実行ファイルを指定してください。', '请指定 Python DLL 或 python/python3 可执行文件。', 'Python DLL या python/python3 निष्पादन फ़ाइल दर्ज करें।', 'حدد ملف DLL الخاص بـ Python أو ملف python/python3 التنفيذي.')),
  (Source: 'Python detectado (%d opção(ões)):';
   Values: ('Python detectado (%d opção(ões)):', 'Detected Python (%d option(s)):', 'Python detectado (%d opciones):', 'Python обнаружен (вариантов: %d):', 'Python détecté (%d option(s)) :', 'Python erkannt (%d Optionen):', 'Python を検出しました（%d 件）:', '检测到 Python（%d 个选项）：', 'Python मिला (%d विकल्प):', 'عُثر على Python (%d من الخيارات):')),
  (Source: 'Linha %d — %s';
   Values: ('Linha %d — %s', 'Line %d — %s', 'Línea %d — %s', 'Строка %d — %s', 'Ligne %d — %s', 'Zeile %d — %s', '%d 行目 — %s', '第 %d 行 — %s', 'पंक्ति %d — %s', 'السطر %d — %s')),
  (Source: 'Encerrado (código %d)';
   Values: ('Encerrado (código %d)', 'Finished (code %d)', 'Finalizado (código %d)', 'Завершено (код %d)', 'Terminé (code %d)', 'Beendet (Code %d)', '終了（コード %d）', '已结束（代码 %d）', 'समाप्त (कोड %d)', 'انتهى (الرمز %d)')),
  (Source: 'Iniciando depuração: ';
   Values: ('Iniciando depuração: ', 'Starting debugger: ', 'Iniciando depuración: ', 'Запуск отладки: ', 'Démarrage du débogage : ', 'Debugging wird gestartet: ', 'デバッグを開始: ', '正在启动调试：', 'डीबगिंग शुरू हो रही है: ', 'جارٍ بدء التصحيح: ')),
  (Source: 'Sessão de depuração encerrada (código %d).';
   Values: ('Sessão de depuração encerrada (código %d).', 'Debug session ended (code %d).', 'Sesión de depuración finalizada (código %d).', 'Сеанс отладки завершён (код %d).', 'Session de débogage terminée (code %d).', 'Debug-Sitzung beendet (Code %d).', 'デバッグセッションが終了しました（コード %d）。', '调试会话已结束（代码 %d）。', 'डीबग सत्र समाप्त हुआ (कोड %d)।', 'انتهت جلسة التصحيح (الرمز %d).'))
);
