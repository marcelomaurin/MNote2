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
procedure MNoteTranslateMainMenu(AMainMenu: TMainMenu);

implementation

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
  I18N_TABLE: array[0..54] of TI18nEntry = (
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
    (Key: 'open_project'; Values: ('Abrir Projeto', 'Open Project', 'Abrir proyecto', 'Открыть проект', 'Ouvrir un projet', 'Projekt öffnen', 'プロジェクトを開く', '打开项目', 'प्रोजेक्ट खोलें', 'فتح مشروع'))
  );

var
  GCurrentLanguage: TMNoteUILanguage = mulPortuguese;
  GMenuOriginalCaptions: TStringList = nil;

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
      Exit(I18N_TABLE[I].Values[GCurrentLanguage]);
  Result := AKey;
end;

function KeyForCanonicalCaption(const ACap: string): string;
var
  S: string;
begin
  S := LowerCase(Trim(StringReplace(ACap, '&', '', [rfReplaceAll])));
  if S = 'file' then Exit('file');
  if S = 'edit' then Exit('edit');
  if S = 'scripts' then Exit('scripts');
  if S = 'search' then Exit('search');
  if S = 'project' then Exit('project');
  if S = 'tools' then Exit('tools');
  if S = 'setup' then Exit('setup');
  if S = 'windows' then Exit('windows');
  if (S = 'navegação') or (S = 'navigation') then Exit('navigation');
  if S = 'ia' then Exit('ai');
  if S = 'view' then Exit('view');
  if S = 'theme' then Exit('theme');
  if S = 'about' then Exit('about');
  if S = 'new' then Exit('new');
  if (S = 'open...') or (S = 'open') then Exit('open');
  if S = 'save' then Exit('save');
  if S = 'save as...' then Exit('save_as');
  if S = 'save all' then Exit('save_all');
  if S = 'close' then Exit('close');
  if S = 'exit' then Exit('exit');
  if S = 'undo' then Exit('undo');
  if S = 'redo' then Exit('redo');
  if S = 'cut' then Exit('cut');
  if S = 'copy' then Exit('copy');
  if S = 'paste' then Exit('paste');
  if S = 'run' then Exit('run');
  if S = 'debug' then Exit('debug');
  if S = 'compile' then Exit('compile');
  if S = 'clean' then Exit('clean');
  if (S = 'pesquisa na aba...') or (S = 'find in tab...') then Exit('find_tab');
  if (S = 'pesquisa em fontes...') or (S = 'find in files...') then Exit('find_files');
  if (S = 'pesquisa por diretório...') or (S = 'find in directory...') then Exit('find_dir');
  if S = 'find next' then Exit('find_next');
  if S = 'find previous' then Exit('find_prev');
  if (S = 'substituir na aba...') or (S = 'replace in tab...') then Exit('replace_tab');
  if S = 'prompt cmd' then Exit('prompt_cmd');
  if S = 'gerador de hash completo...' then Exit('hash_generator');
  if S = 'gerar da aba/seleção (copiar)' then Exit('hash_from_editor');
  if S = 'gerar de arquivo...' then Exit('hash_from_file');
  if S = 'language' then Exit('language');
  if S = 'fonts' then Exit('fonts');
  if S = 'database' then Exit('database');
  if S = 'voice output' then Exit('voice_output');
  if S = 'voice recognition' then Exit('voice_recognition');
  if S = 'fix' then Exit('fix');
  if S = 'on top' then Exit('on_top');
  if S = 'desktop center' then Exit('desktop_center');
  if S = 'janelas abertas...' then Exit('open_windows');
  if S = 'toolbar' then Exit('toolbar');
  if S = 'reset layout' then Exit('reset_layout');
  if S = 'light' then Exit('light');
  if S = 'dark' then Exit('dark');
  if S = 'blue' then Exit('blue');
  if S = 'new project' then Exit('new_project');
  if S = 'open project' then Exit('open_project');
  Result := '';
end;

procedure TranslateMenuItemRecursive(AItem: TMenuItem);
var
  I: Integer;
  ItemKey, OrigCap, KeyName: string;
begin
  if AItem = nil then
    Exit;

  if GMenuOriginalCaptions = nil then
    GMenuOriginalCaptions := TStringList.Create;

  ItemKey := IntToStr(PtrUInt(AItem));
  OrigCap := GMenuOriginalCaptions.Values[ItemKey];
  if OrigCap = '' then
  begin
    OrigCap := AItem.Caption;
    if OrigCap <> '' then
      GMenuOriginalCaptions.Values[ItemKey] := OrigCap;
  end;

  KeyName := KeyForCanonicalCaption(OrigCap);
  if KeyName <> '' then
    AItem.Caption := MNoteTr(KeyName);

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

initialization

finalization
  FreeAndNil(GMenuOriginalCaptions);

end.
