unit mnote_i18n;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Menus, Forms;

type
  TMNoteUILanguage = (
    mulPortuguese,
    mulEnglish,
    mulSpanish,
    mulRussian,
    mulFrench,
    mulGerman,
    mulJapanese,
    mulChinese,
    mulHindi,
    mulArabic
  );

function MNoteGetUILanguage: TMNoteUILanguage;
function MNoteGetUILanguageCode: string;
procedure MNoteSetUILanguage(ALang: TMNoteUILanguage);
procedure MNoteSetUILanguageCode(const ACode: string);
function MNoteUILanguageCode(ALang: TMNoteUILanguage): string;
function MNoteUILanguageDisplayName(ALang: TMNoteUILanguage): string;
function MNoteUILanguageFromCode(const ACode: string): TMNoteUILanguage;

function MNoteTr(const AKey: string): string;
function MNoteUI(const ASource: string): string;
procedure MNoteTranslateResourceText(AOwner: TComponent);
procedure MNoteTranslateMainMenu(AMainMenu: TMainMenu);

implementation

uses TypInfo;

type
  TI18nEntry = record
    Key: string;
    Values: array[TMNoteUILanguage] of string;
  end;

const
  LANG_CODES: array[TMNoteUILanguage] of string = (
    'pt', 'en', 'es', 'ru', 'fr', 'de', 'ja', 'zh', 'hi', 'ar'
  );

  LANG_NAMES: array[TMNoteUILanguage] of string = (
    'Português (Padrão)',
    'English',
    'Español',
    'Русский',
    'Français',
    'Deutsch',
    '日本語',
    '中文',
    'हिन्दी',
    'العربية'
  );

  { Tabela principal de traduções: pt, en, es, ru, fr, de, ja, zh, hi, ar }
  I18N_TABLE: array[0..129] of TI18nEntry = (
    (Key: 'file'; Values: ('Arquivo', 'File', 'Archivo', 'Файл', 'Fichier', 'Datei', 'ファイル', '文件', 'फ़ाइल', 'ملف')),
    (Key: 'edit'; Values: ('Editar', 'Edit', 'Editar', 'Правка', 'Édition', 'Bearbeiten', '編集', '编辑', 'संपादित करें', 'تحرير')),
    (Key: 'scripts'; Values: ('Scripts', 'Scripts', 'Scripts', 'Скрипты', 'Scripts', 'Skripte', 'スクリプト', '脚本', 'स्क्रिप्ट', 'السكربتات')),
    (Key: 'search'; Values: ('Pesquisar', 'Search', 'Buscar', 'Поиск', 'Rechercher', 'Suchen', '検索', '搜索', 'खोजें', 'بحث')),
    (Key: 'project'; Values: ('Projeto', 'Project', 'Proyecto', 'Проект', 'Projet', 'Projekt', 'プロジェクト', '项目', 'प्रोजेक्ट', 'المشروع')),
    (Key: 'tools'; Values: ('Ferramentas', 'Tools', 'Herramientas', 'Инструменты', 'Outils', 'Werkzeuge', 'ツール', '工具', 'उपकरण', 'الأدوات')),
    (Key: 'setup'; Values: ('Configurações', 'Setup', 'Configuración', 'Настройки', 'Paramètres', 'Einstellungen', '設定', '设置', 'सेटिंग्स', 'الإعدادات')),
    (Key: 'windows'; Values: ('Janelas', 'Windows', 'Ventanas', 'Окна', 'Fenêtres', 'Fenster', 'ウィンドウ', '窗口', 'विंडोज़', 'النوافذ')),
    (Key: 'navigation'; Values: ('Navegação', 'Navigation', 'Navegación', 'Навигация', 'Navigation', 'Navigation', 'ナビゲーション', '导航', 'नेविगेशन', 'التنقل')),
    (Key: 'ai'; Values: ('IA', 'AI', 'IA', 'ИИ', 'IA', 'KI', 'AI', 'AI', 'एआई', 'الذكاء الاصطناعي')),
    (Key: 'view'; Values: ('Exibir', 'View', 'Ver', 'Вид', 'Affichage', 'Ansicht', '表示', '视图', 'दृश्य', 'عرض')),
    (Key: 'theme'; Values: ('Tema', 'Theme', 'Tema', 'Тема', 'Thème', 'Design', 'テーマ', '主题', 'थीम', 'السمة')),
    (Key: 'about'; Values: ('Sobre', 'About', 'Acerca de', 'О программе', 'À propos', 'Über', '情報', '关于', 'के बारे में', 'حول')),

    (Key: 'new'; Values: ('Novo', 'New', 'Nuevo', 'Создать', 'Nouveau', 'Neu', '新規', '新建', 'नया', 'جديد')),
    (Key: 'open'; Values: ('Abrir...', 'Open...', 'Abrir...', 'Открыть...', 'Ouvrir...', 'Öffnen...', '開く...', '打开...', 'खोलें...', 'فتح...')),
    (Key: 'save'; Values: ('Salvar', 'Save', 'Guardar', 'Сохранить', 'Enregistrer', 'Speichern', '保存', '保存', 'सहेजें', 'حفظ')),
    (Key: 'save_as'; Values: ('Salvar Como...', 'Save As...', 'Guardar como...', 'Сохранить как...', 'Enregistrer sous...', 'Speichern unter...', '名前を付けて保存...', '另存为...', 'इस रूप में सहेजें...', 'حفظ باسم...')),
    (Key: 'save_all'; Values: ('Salvar Tudo', 'Save All', 'Guardar todo', 'Сохранить все', 'Tout enregistrer', 'Alle speichern', 'すべて保存', '全部保存', 'सभी सहेजें', 'حفظ الكل')),
    (Key: 'close'; Values: ('Fechar', 'Close', 'Cerrar', 'Закрыть', 'Fermer', 'Schließen', '閉じる', '关闭', 'बंद करें', 'إغلاق')),
    (Key: 'exit'; Values: ('Sair', 'Exit', 'Salir', 'Выход', 'Quitter', 'Beenden', '終了', '退出', 'बाहर निकलें', 'خروج')),

    (Key: 'undo'; Values: ('Desfazer', 'Undo', 'Deshacer', 'Отменить', 'Annuler', 'Rückgängig', '元に戻す', '撤销', 'पूर्ववत करें', 'تراجع')),
    (Key: 'redo'; Values: ('Refazer', 'Redo', 'Rehacer', 'Повторить', 'Rétablir', 'Wiederholen', 'やり直し', '重做', 'फिर से करें', 'إعادة')),
    (Key: 'cut'; Values: ('Recortar', 'Cut', 'Cortar', 'Вырезать', 'Couper', 'Ausschneiden', '切り取り', '剪切', 'काटें', 'قص')),
    (Key: 'copy'; Values: ('Copiar', 'Copy', 'Copiar', 'Копировать', 'Copier', 'Kopieren', 'コピー', '复制', 'कॉपी करें', 'نسخ')),
    (Key: 'paste'; Values: ('Colar', 'Paste', 'Pegar', 'Вставить', 'Coller', 'Einfügen', '貼り付け', '粘贴', 'पेस्ट करें', 'لصق')),

    (Key: 'run'; Values: ('Executar', 'Run', 'Ejecutar', 'Запуск', 'Exécuter', 'Ausführen', '実行', '运行', 'चलाएँ', 'تشغيل')),
    (Key: 'debug'; Values: ('Depurar', 'Debug', 'Depurar', 'Отладка', 'Déboguer', 'Debuggen', 'デバッグ', '调试', 'डीबग', 'تصحيح')),
    (Key: 'compile'; Values: ('Compilar', 'Compile', 'Compilar', 'Компилировать', 'Compiler', 'Kompilieren', 'コンパイル', '编译', 'संकलित करें', 'ترجمة')),
    (Key: 'clean'; Values: ('Limpar', 'Clean', 'Limpiar', 'Очистить', 'Nettoyer', 'Bereinigen', 'クリーン', '清理', 'साफ़ करें', 'تنظيف')),

    (Key: 'find_tab'; Values: ('Pesquisa na aba...', 'Find in Tab...', 'Buscar en pestaña...', 'Найти во вкладке...', 'Rechercher dans l''onglet...', 'Im Tab suchen...', 'タブ内を検索...', '在标签页中查找...', 'टैब में खोजें...', 'بحث في التبويب...')),
    (Key: 'find_files'; Values: ('Pesquisa em fontes...', 'Find in Files...', 'Buscar en archivos...', 'Найти в файлах...', 'Rechercher dans les fichiers...', 'In Dateien suchen...', 'ファイル内を検索...', '在文件中查找...', 'फ़ाइलों में खोजें...', 'بحث في الملفات...')),
    (Key: 'find_dir'; Values: ('Pesquisa por diretório...', 'Find in Directory...', 'Buscar en directorio...', 'Найти в папке...', 'Rechercher dans le dossier...', 'Im Verzeichnis suchen...', 'フォルダ内を検索...', '在目录中查找...', 'फ़ोल्डर में खोजें...', 'بحث في المجلد...')),
    (Key: 'find_next'; Values: ('Localizar Próxima', 'Find Next', 'Buscar siguiente', 'Найти далее', 'Rechercher suivant', 'Weitersuchen', '次を検索', '查找下一个', 'अगला खोजें', 'بحث عن التالي')),
    (Key: 'find_prev'; Values: ('Localizar Anterior', 'Find Previous', 'Buscar anterior', 'Найти ранее', 'Rechercher précédent', 'Rückwärts suchen', '前を検索', '查找上一个', 'पिछला खोजें', 'بحث عن السابق')),
    (Key: 'replace_tab'; Values: ('Substituir na aba...', 'Replace in Tab...', 'Reemplazar en pestaña...', 'Заменить во вкладке...', 'Remplacer dans l''onglet...', 'Im Tab ersetzen...', 'タブ内を置換...', '在标签页中替换...', 'टैब में बदलें...', 'استبدال في التبويب...')),

    (Key: 'prompt_cmd'; Values: ('Prompt CMD', 'CMD Prompt', 'Símbolo del sistema', 'Командная строка', 'Invite de commandes', 'Eingabeaufforderung', 'コマンドプロンプト', '命令提示符', 'कमांड प्रॉम्प्ट', 'موجه الأوامر')),
    (Key: 'hash_generator'; Values: ('Gerador de Hash Completo...', 'Full Hash Generator...', 'Generador de Hash completo...', 'Генератор хешей...', 'Générateur de hachage...', 'Hash-Generator...', 'ハッシュ生成器...', '完整哈希生成器...', 'पूर्ण हैश जनरेटर...', 'مولد التجزئة الكامل...')),
    (Key: 'hash_from_editor'; Values: ('Gerar da aba/seleção (copiar)', 'Generate from tab/selection (copy)', 'Generar de pestaña/selección (copiar)', 'Создать из вкладки/выделения (копировать)', 'Générer depuis l''onglet/sélection (copier)', 'Aus Tab/Auswahl erzeugen (kopieren)', 'タブ/選択範囲から生成 (コピー)', '从标签页/选区生成 (复制)', 'टैब/चयन से बनाएँ (कॉपी)', 'توليد من التبويب/التحديد (نسخ)')),
    (Key: 'hash_from_file'; Values: ('Gerar de arquivo...', 'Generate from file...', 'Generar desde archivo...', 'Создать из файла...', 'Générer depuis un fichier...', 'Aus Datei erzeugen...', 'ファイルから生成...', '从文件生成...', 'फ़ाइल से बनाएँ...', 'توليد من ملف...')),

    (Key: 'language'; Values: ('Idioma', 'Language', 'Idioma', 'Язык', 'Langue', 'Sprache', '言語', '语言', 'भाषा', 'اللغة')),
    (Key: 'fonts'; Values: ('Fontes', 'Fonts', 'Fuentes', 'Шрифты', 'Polices', 'Schriftarten', 'フォント', '字体', 'फ़ॉन्ट', 'الخطوط')),
    (Key: 'database'; Values: ('Banco de Dados', 'Database', 'Base de datos', 'База данных', 'Base de données', 'Datenbank', 'データベース', '数据库', 'डेटाबेस', 'قاعدة البيانات')),
    (Key: 'voice_output'; Values: ('Saída de Voz', 'Voice Output', 'Salida de voz', 'Голосовой вывод', 'Synthèse vocale', 'Sprachausgabe', '音声出力', '语音输出', 'वॉइस आउटपुट', 'إخراج الصوت')),
    (Key: 'voice_recognition'; Values: ('Reconhecimento de Voz', 'Voice Recognition', 'Reconocimiento de voz', 'Распознавание речи', 'Reconnaissance vocale', 'Spracherkennung', '音声認識', '语音识别', 'वॉइस पहचान', 'التعرف على الصوت')),

    (Key: 'fix'; Values: ('Fixar', 'Fix', 'Fijar', 'Закрепить', 'Épingler', 'Fixieren', '固定', '固定', 'स्थिर करें', 'تثبيت')),
    (Key: 'on_top'; Values: ('Sempre Visível', 'On Top', 'Siempre visible', 'Поверх всех окон', 'Toujours visible', 'Immer im Vordergrund', '常に最前面', '置顶', 'हमेशा ऊपर', 'دائماً في المقدمة')),
    (Key: 'desktop_center'; Values: ('Centralizar na Tela', 'Desktop Center', 'Centrar en pantalla', 'По центру экрана', 'Centrer sur l''écran', 'Auf Bildschirm zentrieren', '画面中央に配置', '居中显示', 'स्क्रीन के बीच में', 'توسيط على الشاشة')),
    (Key: 'open_windows'; Values: ('Janelas Abertas...', 'Open Windows...', 'Ventanas abiertas...', 'Открытые окна...', 'Fenêtres ouvertes...', 'Offene Fenster...', '開いているウィンドウ...', '打开的窗口...', 'खुली विंडोज़...', 'النوافذ المفتوحة...')),

    (Key: 'toolbar'; Values: ('Barra Superior', 'Toolbar', 'Barra de herramientas', 'Панель инструментов', 'Barre d''outils', 'Symbolleiste', 'ツールバー', '工具栏', 'टूलबार', 'شريط الأدوات')),
    (Key: 'reset_layout'; Values: ('Restaurar Layout', 'Reset Layout', 'Restablecer diseño', 'Сбросить макет', 'Réinitialiser la disposition', 'Layout zurücksetzen', 'レイアウトをリセット', '重置布局', 'लेआउट रीसेट करें', 'إعادة تعيين التخطيط')),

    (Key: 'light'; Values: ('Claro', 'Light', 'Claro', 'Светлая', 'Clair', 'Hell', 'ライト', '浅色', 'हल्का', 'فاتح')),
    (Key: 'dark'; Values: ('Escuro', 'Dark', 'Oscuro', 'Тёмная', 'Sombre', 'Dunkel', 'ダーク', '深色', 'गहरा', 'داكن')),
    (Key: 'blue'; Values: ('Azul', 'Blue', 'Azul', 'Синяя', 'Bleu', 'Blau', 'ブルー', '蓝色', 'नीला', 'أزرق')),

    (Key: 'new_project'; Values: ('Novo Projeto', 'New Project', 'Nuevo proyecto', 'Новый проект', 'Nouveau projet', 'Neues Projekt', '新規プロジェクト', '新建项目', 'नया प्रोजेक्ट', 'مشروع جديد')),
    (Key: 'open_project'; Values: ('Abrir Projeto', 'Open Project', 'Abrir proyecto', 'Открыть проект', 'Ouvrir un projet', 'Projekt öffnen', 'プロジェクトを開く', '打开项目', 'प्रोजेक्ट खोलें', 'فتح مشروع')),
    (Key: 'recent_projects'; Values: ('Projetos Recentes', 'Recent Projects', 'Proyectos recientes', 'Недавние проекты', 'Projets récents', 'Zuletzt geöffnete Projekte', '最近のプロジェクト', '最近的项目', 'हाल के प्रोजेक्ट', 'المشاريع الأخيرة')),
    (Key: 'recent_projects_empty'; Values: ('(Nenhum projeto recente)', '(No recent projects)', '(Sin proyectos recientes)', '(Нет недавних проектов)', '(Aucun projet récent)', '(Keine zuletzt geöffneten Projekte)', '(最近のプロジェクトはありません)', '(没有最近的项目)', '(कोई हालिया प्रोजेक्ट नहीं)', '(لا توجد مشاريع حديثة)')),
    (Key: 'clear_recent_projects'; Values: ('Limpar lista', 'Clear list', 'Limpiar lista', 'Очистить список', 'Effacer la liste', 'Liste leeren', 'リストをクリア', '清空列表', 'सूची साफ़ करें', 'مسح القائمة')),
    (Key: 'cancel'; Values: ('Cancelar', 'Cancel', 'Cancelar', 'Отмена', 'Annuler', 'Abbrechen', 'キャンセル', '取消', 'रद्द करें', 'إلغاء')),
    (Key: 'wizard_back'; Values: ('< Voltar', '< Back', '< Atrás', '< Назад', '< Retour', '< Zurück', '< 戻る', '< 上一步', '< वापस', '< رجوع')),
    (Key: 'wizard_next'; Values: ('Avançar >', 'Next >', 'Siguiente >', 'Далее >', 'Suivant >', 'Weiter >', '次へ >', '下一步 >', 'आगे >', 'التالي >')),
    (Key: 'wizard_finish'; Values: ('Concluir', 'Finish', 'Finalizar', 'Завершить', 'Terminer', 'Abschließen', '完了', '完成', 'पूरा करें', 'إنهاء')),
    (Key: 'find_files_title'; Values: ('Pesquisa em Fontes (Localizar nos Arquivos)', 'Find in Files', 'Buscar en archivos', 'Поиск по файлам', 'Rechercher dans les fichiers', 'In Dateien suchen', 'ファイル内検索', '在文件中查找', 'फ़ाइलों में खोजें', 'البحث في الملفات')),
    (Key: 'find_label'; Values: ('Localizar:', 'Find:', 'Buscar:', 'Найти:', 'Rechercher :', 'Suchen:', '検索:', '查找：', 'खोजें:', 'بحث:')),
    (Key: 'replace_label'; Values: ('Substituir por:', 'Replace with:', 'Reemplazar por:', 'Заменить на:', 'Remplacer par :', 'Ersetzen durch:', '置換後:', '替换为：', 'इससे बदलें:', 'الاستبدال بـ:')),
    (Key: 'folder_label'; Values: ('Pasta:', 'Folder:', 'Carpeta:', 'Папка:', 'Dossier :', 'Ordner:', 'フォルダー:', '文件夹：', 'फ़ोल्डर:', 'المجلد:')),
    (Key: 'find_all'; Values: ('Localizar todos', 'Find all', 'Buscar todo', 'Найти все', 'Tout rechercher', 'Alle suchen', 'すべて検索', '查找全部', 'सभी खोजें', 'بحث عن الكل')),
    (Key: 'replace_files'; Values: ('Substituir nos arquivos', 'Replace in files', 'Reemplazar en archivos', 'Заменить в файлах', 'Remplacer dans les fichiers', 'In Dateien ersetzen', 'ファイル内で置換', '在文件中替换', 'फ़ाइलों में बदलें', 'الاستبدال في الملفات')),
    (Key: 'apply_selected'; Values: ('Aplicar selecionados', 'Apply selected', 'Aplicar selección', 'Применить выбранное', 'Appliquer la sélection', 'Auswahl anwenden', '選択分を適用', '应用所选项', 'चुने गए लागू करें', 'تطبيق المحدد')),
    (Key: 'replace_preview'; Values: ('Preview — Substituir em arquivos', 'Preview — Replace in files', 'Vista previa — Reemplazar en archivos', 'Предпросмотр замены в файлах', 'Aperçu du remplacement', 'Vorschau der Ersetzung', 'ファイル内置換のプレビュー', '文件替换预览', 'फ़ाइलों में बदलाव का पूर्वावलोकन', 'معاينة الاستبدال في الملفات')),
    (Key: 'python_debug_title'; Values: ('Motor de Debug Python (pdb)', 'Python Debugger (pdb)', 'Depurador de Python (pdb)', 'Отладчик Python (pdb)', 'Débogueur Python (pdb)', 'Python-Debugger (pdb)', 'Python デバッガー (pdb)', 'Python 调试器 (pdb)', 'Python डीबगर (pdb)', 'مصحّح Python ‏(pdb)')),
    (Key: 'multiarm_panel_title'; Values: ('MultiArm — Controle e Depuração', 'MultiArm — Control & Debug', 'MultiArm — Control y Depuración', 'MultiArm — Управление и отладка', 'MultiArm — Contrôle et Débogage', 'MultiArm — Steuerung & Debug', 'MultiArm — 制御とデバッグ', 'MultiArm — 控制与调试', 'MultiArm — नियंत्रण और डीबग', 'MultiArm — التحكم والتصحيح')),
    (Key: 'multiarm_connect'; Values: ('Conectar', 'Connect', 'Conectar', 'Подключить', 'Connecter', 'Verbinden', '接続', '连接', 'कनेक्ट', 'اتصال')),
    (Key: 'multiarm_disconnect'; Values: ('Desconectar', 'Disconnect', 'Desconectar', 'Отключить', 'Déconnecter', 'Trennen', '切断', '断开', 'डिस्कनेक्ट', 'قطع الاتصال')),
    (Key: 'multiarm_check'; Values: ('Conferir', 'Check', 'Comprobar', 'Проверить', 'Vérifier', 'Prüfen', '検証', '检查', 'जाँचें', 'فحص')),
    (Key: 'multiarm_simulate'; Values: ('Simular', 'Simulate', 'Simular', 'Симуляция', 'Simuler', 'Simulieren', 'シミュレーション', '模拟', 'सिमुलेट', 'محاكاة')),
    (Key: 'multiarm_run'; Values: ('Executar no MultiArm', 'Run in MultiArm', 'Ejecutar en MultiArm', 'Запуск в MultiArm', 'Exécuter dans MultiArm', 'In MultiArm ausführen', 'MultiArm で実行', '在 MultiArm 中运行', 'MultiArm में चलाएँ', 'تشغيل في MultiArm')),
    (Key: 'multiarm_step'; Values: ('Passo', 'Step', 'Paso', 'Шаг', 'Pas', 'Schritt', 'ステップ', '单步', 'कदम', 'خطوة')),
    (Key: 'multiarm_pause'; Values: ('Pausar', 'Pause', 'Pausar', 'Пауза', 'Pause', 'Pause', '一時停止', '暂停', 'रोकें', 'إيقاف مؤقت')),
    (Key: 'multiarm_continue'; Values: ('Continuar', 'Continue', 'Continuar', 'Продолжить', 'Continuer', 'Fortsetzen', '続行', '继续', 'जारी रखें', 'متابعة')),
    (Key: 'multiarm_stop'; Values: ('PARAR', 'STOP', 'DETENER', 'СТОП', 'ARRÊT', 'STOPP', '停止', '停止', 'रोकें', 'إيقاف')),
    (Key: 'multiarm_bp_line'; Values: ('Linha parada:', 'Break line:', 'Línea parada:', 'Строка:', 'Ligne d''arrêt :', 'Haltezeile:', '停止行:', '断点行:', 'ब्रेक पंक्ति:', 'سطر التوقف:')),
    (Key: 'multiarm_bp_add'; Values: ('+ Ponto', '+ Break', '+ Punto', '+ Точка', '+ Point', '+ Punkt', '+ 追加', '+ 断点', '+ बिंदु', '+ نقطة')),
    (Key: 'multiarm_bp_clear'; Values: ('Limpar', 'Clear', 'Limpiar', 'Очистить', 'Effacer', 'Leeren', 'クリア', '清除', 'साफ़ करें', 'مسح')),
    (Key: 'multiarm_bps_label'; Values: ('Pontos:', 'Breakpoints:', 'Puntos:', 'Точки:', 'Points :', 'Haltepunkte:', 'ブレークポイント:', '断点:', 'ब्रेकप्वाइंट:', 'نقاط التوقف:')),
    (Key: 'multiarm_bps_none'; Values: ('(nenhum)', '(none)', '(ninguno)', '(нет)', '(aucun)', '(keine)', '(なし)', '(无)', '(कोई नहीं)', '(لا شيء)')),
    (Key: 'multiarm_state_label'; Values: ('Estado:', 'State:', 'Estado:', 'Состояние:', 'État :', 'Status:', '状態:', '状态:', 'स्थिति:', 'الحالة:')),
    (Key: 'multiarm_vars_title'; Values: ('Variáveis (em pausa)', 'Variables (paused)', 'Variables (en pausa)', 'Переменные (пауза)', 'Variables (en pause)', 'Variablen (pausiert)', '変数 (一時停止中)', '变量 (暂停)', 'चर (रुका हुआ)', 'المتغيرات (متوقف)')),
    (Key: 'multiarm_refresh'; Values: ('Atualizar', 'Refresh', 'Actualizar', 'Обновить', 'Actualiser', 'Aktualisieren', '更新', '刷新', 'रीफ़्रेश', 'تحديث')),
    (Key: 'multiarm_col_name'; Values: ('Nome', 'Name', 'Nombre', 'Имя', 'Nom', 'Name', '名前', '名称', 'नाम', 'الاسم')),
    (Key: 'multiarm_col_type'; Values: ('Tipo', 'Type', 'Tipo', 'Тип', 'Type', 'Typ', '型', '类型', 'प्रकार', 'النوع')),
    (Key: 'multiarm_col_value'; Values: ('Valor', 'Value', 'Valor', 'Значение', 'Valeur', 'Wert', '値', '值', 'मान', 'القيمة')),
    (Key: 'multiarm_log_title'; Values: ('Registro', 'Log', 'Registro', 'Журнал', 'Journal', 'Protokoll', 'ログ', '日志', 'लॉग', 'السجل')),
    (Key: 'multiarm_target_sim'; Values: ('DESTINO: SIMULAÇÃO', 'TARGET: SIMULATION', 'DESTINO: SIMULACIÓN', 'ЦЕЛЬ: СИМУЛЯЦИЯ', 'CIBLE : SIMULATION', 'ZIEL: SIMULATION', '対象: シミュレーション', '目标: 模拟', 'लक्ष्य: सिमुलेशन', 'الهدف: محاكاة')),
    (Key: 'multiarm_target_real'; Values: ('DESTINO: ROBÔ REAL', 'TARGET: REAL ROBOT', 'DESTINO: ROBOT REAL', 'ЦЕЛЬ: РЕАЛЬНЫЙ РОБОТ', 'CIBLE : ROBOT RÉEL', 'ZIEL: ECHTER ROBOTER', '対象: 実機ロボット', '目标: 实体机器人', 'लक्ष्य: वास्तविक रोबोट', 'الهدف: روبوت حقيقي')),
    (Key: 'multiarm_target_local_sim'; Values: ('DESTINO: SIMULAÇÃO (multiarmc)', 'TARGET: SIMULATION (multiarmc)', 'DESTINO: SIMULACIÓN (multiarmc)', 'ЦЕЛЬ: СИМУЛЯЦИЯ (multiarmc)', 'CIBLE : SIMULATION (multiarmc)', 'ZIEL: SIMULATION (multiarmc)', '対象: シミュレーション (multiarmc)', '目标: 模拟 (multiarmc)', 'लक्ष्य: सिमुलेशन (multiarmc)', 'الهدف: محاكاة (multiarmc)')),
    (Key: 'multiarm_target_disconnected'; Values: ('DESCONECTADO — Destino desconhecido', 'DISCONNECTED — Unknown target', 'DESCONECTADO — Destino desconocido', 'ОТКЛЮЧЕНО — Цель неизвестна', 'DÉCONNECTÉ — Cible inconnue', 'GETRENNT — Ziel unbekannt', '未接続 — 対象不明', '已断开 — 目标未知', 'डिस्कनेक्ट — अज्ञात लक्ष्य', 'غير متصل — هدف غير معروف')),
    (Key: 'multiarm_sim_hint'; Values: ('Simulação local via multiarmc (sem hardware).', 'Local simulation via multiarmc (no hardware).', 'Simulación local mediante multiarmc (sin hardware).', 'Локальная симуляция через multiarmc (без оборудования).', 'Simulation locale via multiarmc (sans matériel).', 'Lokale Simulation über multiarmc (ohne Hardware).', 'multiarmc によるローカルシミュレーション (実機なし)。', '通过 multiarmc 进行本地模拟（无硬件）。', 'multiarmc द्वारा स्थानीय सिमुलेशन (बिना हार्डवेयर)।', 'محاكاة محلية عبر multiarmc (بدون عتاد).')),
    (Key: 'multiarm_connect_hint'; Values: ('Ligue "Ligar IDE (MNote2)" no MultiArm e clique em Conectar.', 'Enable "Turn on IDE (MNote2)" in MultiArm and click Connect.', 'Active "Activar IDE (MNote2)" en MultiArm y pulse Conectar.', 'Включите «Включить IDE (MNote2)» в MultiArm и нажмите Подключить.', 'Activez « Activer IDE (MNote2) » dans MultiArm et cliquez sur Connecter.', 'Aktivieren Sie „IDE einschalten (MNote2)“ in MultiArm und klicken Sie auf Verbinden.', 'MultiArm で「IDE をオン (MNote2)」を有効にして「接続」をクリックしてください。', '在 MultiArm 中启用“开启 IDE (MNote2)”并点击“连接”。', 'MultiArm में "IDE चालू करें (MNote2)" सक्षम करें और कनेक्ट दबाएँ।', 'فعّل "تشغيل IDE (MNote2)" في MultiArm واضغط اتصال.')),
    (Key: 'multiarm_robot_status'; Values: ('Habilitado: %s | Juntas: [%s] | Garra: %s%s', 'Enabled: %s | Joints: [%s] | Gripper: %s%s', 'Habilitado: %s | Articulaciones: [%s] | Pinza: %s%s', 'Включён: %s | Суставы: [%s] | Захват: %s%s', 'Activé : %s | Articulations : [%s] | Pince : %s%s', 'Aktiviert: %s | Gelenke: [%s] | Greifer: %s%s', '有効: %s | 関節: [%s] | グリッパー: %s%s', '已启用: %s | 关节: [%s] | 夹爪: %s%s', 'सक्षम: %s | जोड़: [%s] | ग्रिपर: %s%s', 'مُفعّل: %s | المفاصل: [%s] | القابض: %s%s')),
    (Key: 'multiarm_yes'; Values: ('Sim', 'Yes', 'Sí', 'Да', 'Oui', 'Ja', 'はい', '是', 'हाँ', 'نعم')),
    (Key: 'multiarm_no'; Values: ('Não', 'No', 'No', 'Нет', 'Non', 'Nein', 'いいえ', '否', 'नहीं', 'لا')),
    (Key: 'multiarm_awaiting_approval'; Values: ('Aguardando aceite do operador no MultiArm...', 'Waiting for operator approval in MultiArm...', 'Esperando aprobación del operador en MultiArm...', 'Ожидание подтверждения оператора в MultiArm...', 'En attente de l''accord de l''opérateur dans MultiArm...', 'Warte auf Bedienerfreigabe in MultiArm...', 'MultiArm でのオペレーター承認待ち...', '等待 MultiArm 中的操作员批准...', 'MultiArm में ऑपरेटर की स्वीकृति की प्रतीक्षा...', 'بانتظار موافقة المشغّل في MultiArm...')),
    (Key: 'multiarm_line_fmt'; Values: ('linha %d', 'line %d', 'línea %d', 'строка %d', 'ligne %d', 'Zeile %d', '%d 行', '第 %d 行', 'पंक्ति %d', 'السطر %d')),
    (Key: 'multiarm_no_mpas'; Values: ('Abra ou selecione um programa .mpas para usar o MultiArm.', 'Open or select a .mpas program to use MultiArm.', 'Abra o seleccione un programa .mpas para usar MultiArm.', 'Откройте или выберите программу .mpas для работы с MultiArm.', 'Ouvrez ou sélectionnez un programme .mpas pour utiliser MultiArm.', 'Öffnen oder wählen Sie ein .mpas-Programm für MultiArm.', 'MultiArm を使用するには .mpas プログラムを開くか選択してください。', '请打开或选择 .mpas 程序以使用 MultiArm。', 'MultiArm का उपयोग करने के लिए .mpas प्रोग्राम खोलें या चुनें।', 'افتح أو اختر برنامج ‎.mpas لاستخدام MultiArm.')),
    (Key: 'multiarm_open_app'; Values: ('Abrir o MultiArm', 'Open MultiArm', 'Abrir MultiArm', 'Открыть MultiArm', 'Ouvrir MultiArm', 'MultiArm öffnen', 'MultiArm を開く', '打开 MultiArm', 'MultiArm खोलें', 'فتح MultiArm')),
    (Key: 'multiarm_pick_exe'; Values: ('Localizar executável do MultiArm', 'Locate MultiArm executable', 'Buscar ejecutable de MultiArm', 'Указать исполняемый файл MultiArm', 'Localiser l''exécutable MultiArm', 'MultiArm-Programm suchen', 'MultiArm の実行ファイルを選択', '选择 MultiArm 可执行文件', 'MultiArm निष्पादनीय चुनें', 'تحديد ملف MultiArm التنفيذي')),
    (Key: 'multiarm_exe_missing'; Values: ('MultiArm não encontrado.', 'MultiArm not found.', 'No se encontró MultiArm.', 'MultiArm не найден.', 'MultiArm introuvable.', 'MultiArm nicht gefunden.', 'MultiArm が見つかりません。', '未找到 MultiArm。', 'MultiArm नहीं मिला।', 'تعذر العثور على MultiArm.')),
    (Key: 'multiarm_already_open'; Values: ('MultiArm já está aberto.', 'MultiArm is already open.', 'MultiArm ya está abierto.', 'MultiArm уже открыт.', 'MultiArm est déjà ouvert.', 'MultiArm ist bereits geöffnet.', 'MultiArm はすでに開いています。', 'MultiArm 已经打开。', 'MultiArm पहले से खुला है।', 'برنامج MultiArm مفتوح بالفعل.')),
    (Key: 'multiarm_alarm'; Values: ('ALARME', 'ALARM', 'ALARMA', 'ТРЕВОГА', 'ALARME', 'ALARM', 'アラーム', '警报', 'अलार्म', 'إنذار')),
    (Key: 'multiarm_tag_error'; Values: ('Erro', 'Error', 'Error', 'Ошибка', 'Erreur', 'Fehler', 'エラー', '错误', 'त्रुटि', 'خطأ')),
    (Key: 'multiarm_tag_state'; Values: ('Estado', 'State', 'Estado', 'Состояние', 'État', 'Status', '状態', '状态', 'स्थिति', 'الحالة')),
    (Key: 'multiarm_check_ok'; Values: ('[Conferir] Programa válido (0 erros).', '[Check] Valid program (0 errors).', '[Comprobar] Programa válido (0 errores).', '[Проверка] Программа корректна (0 ошибок).', '[Vérifier] Programme valide (0 erreur).', '[Prüfen] Gültiges Programm (0 Fehler).', '[検証] プログラムは有効です (エラー 0)。', '[检查] 程序有效 (0 个错误)。', '[जाँच] मान्य प्रोग्राम (0 त्रुटियाँ)।', '[فحص] البرنامج صالح (0 أخطاء).')),
    (Key: 'multiarm_check_errors'; Values: ('[Conferir] %d erro(s) encontrado(s).', '[Check] %d error(s) found.', '[Comprobar] %d error(es) encontrado(s).', '[Проверка] Найдено ошибок: %d.', '[Vérifier] %d erreur(s) trouvée(s).', '[Prüfen] %d Fehler gefunden.', '[検証] %d 件のエラーが見つかりました。', '[检查] 发现 %d 个错误。', '[जाँच] %d त्रुटि(याँ) मिलीं।', '[فحص] تم العثور على %d خطأ/أخطاء.')),
    (Key: 'multiarm_connected_log'; Values: ('[MultiArm] Conectado em 127.0.0.1.', '[MultiArm] Connected to 127.0.0.1.', '[MultiArm] Conectado a 127.0.0.1.', '[MultiArm] Подключено к 127.0.0.1.', '[MultiArm] Connecté à 127.0.0.1.', '[MultiArm] Verbunden mit 127.0.0.1.', '[MultiArm] 127.0.0.1 に接続しました。', '[MultiArm] 已连接到 127.0.0.1。', '[MultiArm] 127.0.0.1 से कनेक्ट हुआ।', '[MultiArm] تم الاتصال بـ 127.0.0.1.')),
    (Key: 'multiarm_disconnected_log'; Values: ('[MultiArm] Desconectado.', '[MultiArm] Disconnected.', '[MultiArm] Desconectado.', '[MultiArm] Отключено.', '[MultiArm] Déconnecté.', '[MultiArm] Getrennt.', '[MultiArm] 切断しました。', '[MultiArm] 已断开连接。', '[MultiArm] डिस्कनेक्ट हुआ।', '[MultiArm] تم قطع الاتصال.')),
    (Key: 'multiarm_state_parado'; Values: ('parado', 'stopped', 'detenido', 'остановлено', 'arrêté', 'gestoppt', '停止', '已停止', 'रुका', 'متوقف')),
    (Key: 'multiarm_state_executando'; Values: ('executando', 'running', 'ejecutando', 'выполняется', 'en cours', 'läuft', '実行中', '运行中', 'चल रहा है', 'قيد التشغيل')),
    (Key: 'multiarm_state_pausado'; Values: ('pausado', 'paused', 'en pausa', 'пауза', 'en pause', 'pausiert', '一時停止', '已暂停', 'रुका हुआ', 'متوقف مؤقتاً')),
    (Key: 'multiarm_state_terminado'; Values: ('terminado', 'finished', 'terminado', 'завершено', 'terminé', 'beendet', '完了', '已完成', 'समाप्त', 'منتهٍ')),
    (Key: 'multiarm_state_erro'; Values: ('erro', 'error', 'error', 'ошибка', 'erreur', 'Fehler', 'エラー', '错误', 'त्रुटि', 'خطأ')),
    (Key: 'multiarm_err_conn_closed'; Values: ('Ligação com o MultiArm foi encerrada.', 'Connection to MultiArm was closed.', 'Se cerró la conexión con MultiArm.', 'Соединение с MultiArm закрыто.', 'Connexion à MultiArm fermée.', 'Verbindung zu MultiArm geschlossen.', 'MultiArm への接続が閉じられました。', '与 MultiArm 的连接已关闭。', 'MultiArm से कनेक्शन बंद हो गया।', 'تم إغلاق الاتصال بـ MultiArm.')),
    (Key: 'multiarm_err_conn_lost'; Values: ('Erro na ligação com o MultiArm.', 'MultiArm connection error.', 'Error de conexión con MultiArm.', 'Ошибка соединения с MultiArm.', 'Erreur de connexion à MultiArm.', 'MultiArm-Verbindungsfehler.', 'MultiArm 接続エラー。', 'MultiArm 连接错误。', 'MultiArm कनेक्शन त्रुटि।', 'خطأ في الاتصال بـ MultiArm.')),
    (Key: 'multiarm_err_max_msg'; Values: ('Mensagem do servidor excedeu 4 MB.', 'Server message exceeded 4 MB.', 'El mensaje del servidor superó 4 MB.', 'Сообщение сервера превысило 4 МБ.', 'Le message du serveur dépasse 4 Mo.', 'Servernachricht überschreitet 4 MB.', 'サーバーメッセージが 4 MB を超えました。', '服务器消息超过 4 MB。', 'सर्वर संदेश 4 MB से अधिक हो गया।', 'تجاوزت رسالة الخادم 4 ميجابايت.')),
    (Key: 'multiarm_sim_local'; Values: ('Simulação local (multiarmc)', 'Local simulation (multiarmc)', 'Simulación local (multiarmc)', 'Локальная симуляция (multiarmc)', 'Simulation locale (multiarmc)', 'Lokale Simulation (multiarmc)', 'ローカルシミュレーション (multiarmc)', '本地模拟 (multiarmc)', 'स्थानीय सिमुलेशन (multiarmc)', 'محاكاة محلية (multiarmc)')),
    (Key: 'multiarm_sim_done'; Values: ('Simulação local concluída', 'Local simulation finished', 'Simulación local finalizada', 'Локальная симуляция завершена', 'Simulation locale terminée', 'Lokale Simulation beendet', 'ローカルシミュレーション完了', '本地模拟完成', 'स्थानीय सिमुलेशन पूर्ण', 'انتهت المحاكاة المحلية')),
    (Key: 'multiarm_sim_stopped'; Values: ('Simulação interrompida', 'Simulation stopped', 'Simulación detenida', 'Симуляция остановлена', 'Simulation arrêtée', 'Simulation gestoppt', 'シミュレーション中断', '模拟已停止', 'सिमुलेशन रोका गया', 'توقفت المحاكاة')),
    (Key: 'multiarm_comp_camera'; Values: ('Câmera', 'Camera', 'Cámara', 'Камера', 'Caméra', 'Kamera', 'カメラ', '相机', 'कैमरा', 'كاميرا')),
    (Key: 'multiarm_comp_area'; Values: ('Área', 'Area', 'Área', 'Область', 'Zone', 'Bereich', 'エリア', '区域', 'क्षेत्र', 'منطقة')),
    (Key: 'multiarm_comp_object'; Values: ('Objeto', 'Object', 'Objeto', 'Объект', 'Objet', 'Objekt', 'オブジェクト', '对象', 'वस्तु', 'كائن'))
  );

type
  TMNoteUIText = record
    Source: string;
    Values: array[TMNoteUILanguage] of string;
  end;

{$I mnote_ui_texts.inc}

var
  GCurrentLanguage: TMNoteUILanguage = mulPortuguese;

function MNoteGetUILanguage: TMNoteUILanguage;
begin
  Result := GCurrentLanguage;
end;

function MNoteGetUILanguageCode: string;
begin
  Result := LANG_CODES[GCurrentLanguage];
end;

procedure MNoteSetUILanguage(ALang: TMNoteUILanguage);
begin
  GCurrentLanguage := ALang;
end;

procedure MNoteSetUILanguageCode(const ACode: string);
begin
  GCurrentLanguage := MNoteUILanguageFromCode(ACode);
end;

function MNoteUILanguageCode(ALang: TMNoteUILanguage): string;
begin
  Result := LANG_CODES[ALang];
end;

function MNoteUILanguageDisplayName(ALang: TMNoteUILanguage): string;
begin
  Result := LANG_NAMES[ALang];
end;

function MNoteUILanguageFromCode(const ACode: string): TMNoteUILanguage;
var
  L: TMNoteUILanguage;
  Norm: string;
begin
  Norm := LowerCase(Trim(ACode));
  for L := Low(TMNoteUILanguage) to High(TMNoteUILanguage) do
    if Norm = LANG_CODES[L] then
      Exit(L);
  if (Norm = 'pt-br') or (Norm = 'portuguese') then Exit(mulPortuguese);
  if (Norm = 'en-us') or (Norm = 'english') then Exit(mulEnglish);
  if (Norm = 'es-es') or (Norm = 'spanish') then Exit(mulSpanish);
  if (Norm = 'russian') then Exit(mulRussian);
  if (Norm = 'french') then Exit(mulFrench);
  if (Norm = 'german') then Exit(mulGerman);
  if (Norm = 'japanese') then Exit(mulJapanese);
  if (Norm = 'chinese') or (Norm = 'zh-cn') then Exit(mulChinese);
  if (Norm = 'hindi') or (Norm = 'indian') then Exit(mulHindi);
  if (Norm = 'arabic') then Exit(mulArabic);
  Result := mulPortuguese;
end;

function MNoteTr(const AKey: string): string;
var
  I: Integer;
begin
  for I := Low(I18N_TABLE) to High(I18N_TABLE) do
    if SameText(I18N_TABLE[I].Key, AKey) then
    begin
      Result := I18N_TABLE[I].Values[GCurrentLanguage];
      if Result = '' then Result := I18N_TABLE[I].Values[mulEnglish];
      Exit;
    end;
  Result := AKey;
end;

function MNoteUI(const ASource: string): string;
var
  I: Integer;
begin
  for I := Low(UI_TEXTS) to High(UI_TEXTS) do
    if UI_TEXTS[I].Source = ASource then
    begin
      Result := UI_TEXTS[I].Values[GCurrentLanguage];
      if Result = '' then Result := UI_TEXTS[I].Values[mulEnglish];
      Exit;
    end;
  Result := ASource;
end;

procedure MNoteTranslateResourceText(AOwner: TComponent);
const
  TextProperties: array[0..2] of string = ('Caption', 'Hint', 'TextHint');
var
  I: Integer;
  PropName, Source, Localized: string;
  Info: PPropInfo;
begin
  for PropName in TextProperties do
  begin
    Info := GetPropInfo(AOwner, PropName);
    if (Info = nil) or (Info^.PropType^.Kind <> tkAString) then Continue;
    Source := GetStrProp(AOwner, Info);
    Localized := MNoteUI(Source);
    if Localized <> Source then SetStrProp(AOwner, Info, Localized);
  end;
  for I := 0 to AOwner.ComponentCount - 1 do
    MNoteTranslateResourceText(AOwner.Components[I]);
end;

function KeyForMenuItem(const AName: string): string;
begin
  case LowerCase(AName) of
    'menuitem1': Result := 'file';
    'btnovo': Result := 'new';
    'mncarregar': Result := 'open';
    'mnsalvarcomo': Result := 'save_as';
    'miconfig': Result := 'setup';
    'mnsalvar': Result := 'save';
    'menuitem9': Result := 'save_all';
    'menuitem6': Result := 'exit';
    'menuitem3': Result := 'edit';
    'micopy': Result := 'copy';
    'mipaste': Result := 'paste';
    'menuitem14': Result := 'cut';
    'miundo': Result := 'undo';
    'miredo': Result := 'redo';
    'mnscript', 'miscriptsconfig': Result := 'scripts';
    'mnrun': Result := 'run';
    'mndebug': Result := 'debug';
    'mnclean': Result := 'clean';
    'mncompile': Result := 'compile';
    'menuitem22': Result := 'project';
    'menuitem23': Result := 'new_project';
    'menuitem24': Result := 'open_project';
    'mirecentprojects': Result := 'recent_projects';
    'menuitem25', 'mnfechar', 'mnfechar2': Result := 'close';
    'menuitem12': Result := 'tools';
    'mipromptcmd': Result := 'prompt_cmd';
    'mimd5fromeditor', 'misha1fromeditor', 'misha256fromeditor', 'misha512fromeditor': Result := 'hash_from_editor';
    'mimd5fromfile', 'misha1fromfile', 'misha256fromfile', 'misha512fromfile': Result := 'hash_from_file';
    'mihashgenerator': Result := 'hash_generator';
    'mnsetup': Result := 'setup';
    'miiaconfig', 'i18n_ai': Result := 'ai';
    'mivoiceoutputconfig': Result := 'voice_output';
    'mivoicerecognitionconfig': Result := 'voice_recognition';
    'midatabaseconfig': Result := 'database';
    'mnfont': Result := 'fonts';
    'menuitem5': Result := 'language';
    'menuitem13': Result := 'windows';
    'mnfixw', 'mnfixar': Result := 'fix';
    'mnontopw', 'mnstay': Result := 'on_top';
    'mndesktopcenterw', 'mndesktopcenter': Result := 'desktop_center';
    'mnwindowmanagerw': Result := 'open_windows';
    'menuitem10': Result := 'about';
    'i18n_search': Result := 'search';
    'i18n_find_tab': Result := 'find_tab';
    'i18n_find_files': Result := 'find_files';
    'i18n_find_dir': Result := 'find_dir';
    'i18n_find_next': Result := 'find_next';
    'i18n_find_prev': Result := 'find_prev';
    'i18n_replace_tab': Result := 'replace_tab';
    'i18n_navigation': Result := 'navigation';
    'i18n_theme': Result := 'theme';
    'i18n_toolbar': Result := 'toolbar';
    'i18n_light': Result := 'light';
    'i18n_dark': Result := 'dark';
    'i18n_blue': Result := 'blue';
  else
    Result := '';
  end;
end;

procedure TranslateMenuItemRecursive(AItem: TMenuItem);
var
  I: Integer;
  KeyName: string;
begin
  if AItem = nil then Exit;
  KeyName := KeyForMenuItem(AItem.Name);
  if KeyName <> '' then
    AItem.Caption := MNoteTr(KeyName)
  else
    case LowerCase(AItem.Name) of
      'menuitem15': AItem.Caption := MNoteUI('Pastas');
      'miporrada': AItem.Caption := MNoteUI('Stress Web API Studio');
      'mitestarpython': AItem.Caption := MNoteUI('Testar componente Python');
      'menuitem17': AItem.Caption := MNoteUI('Selecionar');
      'miselectall': AItem.Caption := MNoteUI('Selecionar Tudo');
      'miselectcmd': AItem.Caption := MNoteUI('Selecionar Comando');
      'miselectblock': AItem.Caption := MNoteUI('Selecionar Bloco');
      'mnpesqitem': AItem.Caption := MNoteUI('Localizar');
      'mnreplaceitem': AItem.Caption := MNoteUI('Substituir');
      'mninstall': AItem.Caption := MNoteUI('Instalar');
      'menuitem26': AItem.Caption := MNoteUI('Salvar Projeto');
      'menuitem16': AItem.Caption := MNoteUI('Visualizador de Log');
      'mnijsonvalid': AItem.Caption := MNoteUI('Validar JSON');
      'midiagnosticopython': AItem.Caption := MNoteUI('Diagnóstico Python');
    end;

  for I := 0 to AItem.Count - 1 do
    TranslateMenuItemRecursive(AItem.Items[I]);
end;

procedure MNoteTranslateMainMenu(AMainMenu: TMainMenu);
var
  I: Integer;
begin
  if AMainMenu = nil then
    Exit;
  for I := 0 to AMainMenu.Items.Count - 1 do
    TranslateMenuItemRecursive(AMainMenu.Items[I]);
end;

end.
