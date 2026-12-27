{ tFolderAudit – hồ sơ báo cáo (profile) & cài đặt ứng dụng.
  Chế độ portable: nếu thư mục chứa tFolderAudit.exe ghi được (và không nằm trong Program Files)
  thì cài đặt + hồ sơ lưu ngay cạnh exe; ngược lại lưu ở %APPDATA%\tinsoftware\tFolderAudit. }
unit tfa_profiles;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, IniFiles, tfa_rephead, tfa_style;

type

  { TReportProfile }

  TReportProfile = class
  public
    Name: string;
    Title: string;          // tiêu đề báo cáo
    Org: string;            // đơn vị / công ty
    Author: string;         // người lập
    LogoFile: string;       // logo đơn vị (PNG / JPG) – tuỳ chọn
    Notes: string;          // ghi chú in ở cuối báo cáo
    SecDrive: Boolean;      // tổng quan ổ đĩa
    SecSummary: Boolean;    // tóm tắt
    SecAdvice: Boolean;     // nhận xét & khuyến nghị
    SecTree: Boolean;       // cây thư mục
    SecTreemap: Boolean;    // bản đồ dung lượng (treemap)
    SecTopDirs: Boolean;    // thư mục chứa nhiều dữ liệu nhất
    SecTopFiles: Boolean;   // file lớn nhất
    SecTypes: Boolean;      // theo loại file
    SecAge: Boolean;        // theo tuổi file
    SecDenied: Boolean;     // thư mục không đọc được
    SecUnits: Boolean;      // theo nhóm dữ liệu (phòng ban…)
    Units: string;          // thư mục làm nhóm dữ liệu, tương đối so với gốc, ngăn cách ";" – "*" = mọi thư mục con, VD: A\*;B;C
    UnitsRest: Boolean;     // thêm dòng "Phần còn lại" (dữ liệu không thuộc nhóm dữ liệu nào)
    UnitsNet: Boolean;      // nhóm dữ liệu nằm trong nhóm dữ liệu khác: trừ dung lượng nhóm con khỏi nhóm cha
    UnitScope: Boolean;     // phạm vi báo cáo = chỉ các nhóm dữ liệu đã ánh xạ (False = toàn bộ thư mục đã quét)
    SplitBy: Integer;       // xuất tách file: 0 không · 1 mỗi nhóm dữ liệu · 2 mỗi khối (tfa_split)
    SplitSummary: Boolean;  // khi tách: kèm báo cáo tổng hợp
    SplitOneFile: Boolean;  // khi tách: một file – tổng quan trước, chi tiết từng nhóm dữ liệu ở các trang sau
    SecCross: Boolean;      // phân tích nhiều chiều: nhóm dữ liệu × loại file, nhóm dữ liệu × tuổi file
    SecCompare: Boolean;    // so sánh với lần quét trước (lịch sử lưu trên máy)
    SecTrend: Boolean;      // xu hướng dung lượng + dự báo đầy ổ (lịch sử lưu trên máy)
    SecOwners: Boolean;     // dung lượng theo chủ sở hữu file – đọc chủ sở hữu từng file (chậm), mặc định tắt
    SecManifest: Boolean;   // xuất kèm danh mục SHA-256 (PRO · thử nghiệm) – đọc nội dung từng file (rất chậm), mặc định tắt
    SecPerm: Boolean;       // kết hợp dung lượng × phân quyền (đọc quyền tới PermDepth level – chỉ đọc)
    PermDepth: Integer;     // số level đọc quyền cho mục kết hợp (thư mục gốc = 1)
    PermProfile: string;    // hồ sơ phân quyền dùng cho mục kết hợp ('' = hồ sơ đang chọn ở thẻ Phân quyền)
    Clean: Boolean;         // báo cáo sạch: không ghi tên / logo / chân trang tFolderAudit
    // thông tin đầu / cuối báo cáo (xem tfa_rephead)
    Subtitle, DocNo, DocDate, Recipient, Classif, Footer: string;
    DateFmt: Integer;
    HideTech: Boolean;
    TreeDepth: Integer;
    TreeMinPct: Double;     // bỏ thư mục nhỏ hơn x% tổng
    TopDirs: Integer;
    TopFiles: Integer;
    TopTypes: Integer;
    OldYears: Integer;      // file cũ hơn N năm → gợi ý lưu trữ
    WarnUsedPct: Integer;   // cảnh báo ổ đĩa dùng trên x%
    ShowAlloc: Boolean;     // thêm cột "Trên đĩa"
    Landscape: Boolean;     // PDF khổ ngang
    Style: TReportStyle;    // trình bày: phông, cỡ chữ, khổ giấy, lề, màu (tfa_style)
    CsvSep: Char;
    constructor Create;
    procedure Assign(Src: TReportProfile);
    procedure LoadFromIni(Ini: TCustomIniFile; const Sec: string);
    procedure SaveToIni(Ini: TCustomIniFile; const Sec: string);
    function Head: TReportHead;
  end;

  { TProfileList }

  TProfileList = class
  private
    FItems: TList;
    function GetItem(I: Integer): TReportProfile;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Count: Integer;
    function Find(const AName: string): TReportProfile;
    function IndexOf(const AName: string): Integer;
    function Add(P: TReportProfile): Integer;
    procedure Delete(I: Integer);
    procedure LoadAll;
    procedure SaveAll;
    procedure AddDefaults;
    property Items[I: Integer]: TReportProfile read GetItem; default;
  end;

  { TAppSettings }

  TAppSettings = class
  public
    LastPath: string;
    Recent: TStringList;
    ShowFiles: Boolean;
    ShellMenu: Boolean;     // hiện menu chuột phải của Windows
    Threads: Integer;
    Excludes: string;
    LastProfile: string;
    ExportDir: string;
    FmtHtml, FmtPdf, FmtCsv, OpenAfter: Boolean;
    WinLeft, WinTop, WinWidth, WinHeight: Integer;
    WinMax: Boolean;
    // thẻ Phân quyền
    PermDepth: Integer;
    PermDepthAt, PermUserMap, PermColors, PermSkipDirs, PermSkipUsers: string;
    PermLdap, PermAdmins: Boolean;
    PermHead: TReportHead;  // thông tin đầu / cuối báo cáo phân quyền (gồm Báo cáo sạch)
    UiZoom: Integer;        // cỡ chữ & giao diện (%), mặc định 110
    ShowPromo: Boolean;     // ô giới thiệu app khác của tinsoftware ở thanh trạng thái (tfa_promo)
    Lang: string;           // ngôn ngữ giao diện & báo cáo: auto (theo Windows) | vi | en | mã có file .po
    History: Boolean;       // lưu lịch sử quét trên máy để so sánh giữa các lần quét
    // thẻ Trùng lặp (TrungLap – tfa_dup)
    DupMinSize: Int64;      // byte, mặc định 500 KB
    DupCat: string;         // khoá loại file (rỗng = tất cả) – DUP_CATS
    DupKeep: Integer;       // quy tắc chọn bản giữ lại – KEEP_*
    DupPreferDir: string;   // thư mục ưu tiên giữ (quy tắc KEEP_PREFER)
    DupQuarDir: string;     // thư mục cách ly (rỗng = <ổ>\tFolderAudit-CachLy)
    DupCache: Boolean;      // bộ nhớ đệm mã băm
    DupMode: Integer;       // kiểu tìm – DM_* (0 nội dung · 1 trùng tên · 2 tên gần giống · 3 chuỗi sao lưu)
    DupSim: Integer;        // % giống tối thiểu (tên gần giống)
    DupPolicy: string;      // chính sách giữ chuỗi sao lưu: keep:7 · age:90,3 · 7d,4w,12m,2y
    DupAcross: Boolean;     // chuỗi sao lưu gộp nhiều thư mục
    DupSort: Integer;       // sắp xếp nhóm – DSORT_*
    View: TStringList;      // tuỳ chọn hiển thị cây / treemap (mục [view] – tên=giá trị)
    function VInt(const Key: string; Def: Integer): Integer;
    function VBool(const Key: string; Def: Boolean): Boolean;
    function VStr(const Key, Def: string): string;
    procedure SetV(const Key, Value: string);
    procedure SetVInt(const Key: string; Value: Integer);
    procedure SetVBool(const Key: string; Value: Boolean);
    constructor Create;
    destructor Destroy; override;
    procedure Load;
    procedure Save;
    procedure AddRecent(const P: string);
  end;

function ConfigDir: string;
function IsPortable: Boolean;
function DefaultProfile: TReportProfile;

implementation

uses
  Math, tfa_fmt, tfa_sys, tfa_i18n;

var
  GConfigDir: string = '';
  GPortable: Boolean = False;

function DirWritable(const Dir: string): Boolean;
var
  f: string;
  h: THandle;
begin
  Result := False;
  f := IncludeTrailingPathDelimiter(Dir) + '.tfa_write_test';
  try
    h := FileCreate(f);
    if h <> THandle(-1) then
    begin
      FileClose(h);
      DeleteFile(f);
      Result := True;
    end;
  except
    Result := False;
  end;
end;

procedure ResolveConfigDir;
var
  exe, pf, pf86, app: string;
begin
  // TFA_CONFIG: thư mục cấu hình cố định (bản máy chủ / Docker: /config)
  if GetEnvironmentVariable('TFA_CONFIG') <> '' then
  begin
    GConfigDir := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TFA_CONFIG'));
    GPortable := False;
    ForceDirectories(GConfigDir);
    Exit;
  end;
  exe := ExeDir;
  pf := LowerCase(GetEnvironmentVariable('ProgramFiles'));
  pf86 := LowerCase(GetEnvironmentVariable('ProgramFiles(x86)'));
  GPortable := DirWritable(exe) and
    not ((pf <> '') and (Pos(pf, LowerCase(exe)) = 1)) and
    not ((pf86 <> '') and (Pos(pf86, LowerCase(exe)) = 1));
  if GPortable then
    GConfigDir := exe
  else
  begin
    {$IFDEF WINDOWS}
    app := GetEnvironmentVariable('APPDATA');
    if app = '' then
      app := GetUserDir;
    GConfigDir := IncludeTrailingPathDelimiter(app) + 'tinsoftware' + PathDelim + 'tFolderAudit' + PathDelim;
    {$ELSE}
    GConfigDir := IncludeTrailingPathDelimiter(GetUserDir) + '.config' + PathDelim + 'tFolderAudit' + PathDelim;
    {$ENDIF}
    ForceDirectories(GConfigDir);
  end;
end;

function ConfigDir: string;
begin
  if GConfigDir = '' then
    ResolveConfigDir;
  Result := IncludeTrailingPathDelimiter(GConfigDir);
end;

function IsPortable: Boolean;
begin
  if GConfigDir = '' then
    ResolveConfigDir;
  Result := GPortable;
end;

function ProfilesDir: string;
begin
  Result := ConfigDir + 'profiles' + PathDelim;
end;

{ TReportProfile }

constructor TReportProfile.Create;
begin
  inherited Create;
  Name := _('Chi tiết cho IT');
  Title := _('Báo cáo dung lượng thư mục');
  SecDrive := True;
  SecSummary := True;
  SecAdvice := True;
  SecTree := True;
  SecTreemap := True;
  SecTopDirs := True;
  SecTopFiles := True;
  SecTypes := True;
  SecAge := True;
  SecDenied := True;
  SecUnits := False;
  SecCross := False;
  SecCompare := True;
  SecTrend := True;
  SecOwners := False;
  SecManifest := False;
  Clean := False;
  Units := '*';
  UnitsRest := True;
  UnitsNet := True;
  UnitScope := False;
  SplitBy := 0;
  SplitSummary := True;
  SplitOneFile := False;
  SecPerm := False;
  PermDepth := 2;
  PermProfile := '';
  TreeDepth := 3;
  TreeMinPct := 1;
  TopDirs := 20;
  TopFiles := 50;
  TopTypes := 15;
  OldYears := 2;
  WarnUsedPct := 85;
  ShowAlloc := True;
  Landscape := False;
  Style := DefaultReportStyle;
  CsvSep := ';';
end;

procedure TReportProfile.Assign(Src: TReportProfile);
begin
  Name := Src.Name;
  Title := Src.Title;
  Org := Src.Org;
  Author := Src.Author;
  LogoFile := Src.LogoFile;
  Notes := Src.Notes;
  SecDrive := Src.SecDrive;
  SecSummary := Src.SecSummary;
  SecAdvice := Src.SecAdvice;
  SecTree := Src.SecTree;
  SecTreemap := Src.SecTreemap;
  SecTopDirs := Src.SecTopDirs;
  SecTopFiles := Src.SecTopFiles;
  SecTypes := Src.SecTypes;
  SecAge := Src.SecAge;
  SecDenied := Src.SecDenied;
  SecUnits := Src.SecUnits;
  SecCross := Src.SecCross;
  SecCompare := Src.SecCompare;
  SecTrend := Src.SecTrend;
  SecOwners := Src.SecOwners;
  SecManifest := Src.SecManifest;
  Clean := Src.Clean;
  Subtitle := Src.Subtitle;
  DocNo := Src.DocNo;
  DocDate := Src.DocDate;
  Recipient := Src.Recipient;
  Classif := Src.Classif;
  Footer := Src.Footer;
  DateFmt := Src.DateFmt;
  HideTech := Src.HideTech;
  Units := Src.Units;
  UnitsRest := Src.UnitsRest;
  UnitsNet := Src.UnitsNet;
  UnitScope := Src.UnitScope;
  SplitBy := Src.SplitBy;
  SplitSummary := Src.SplitSummary;
  SplitOneFile := Src.SplitOneFile;
  SecPerm := Src.SecPerm;
  PermDepth := Src.PermDepth;
  PermProfile := Src.PermProfile;
  TreeDepth := Src.TreeDepth;
  TreeMinPct := Src.TreeMinPct;
  TopDirs := Src.TopDirs;
  TopFiles := Src.TopFiles;
  TopTypes := Src.TopTypes;
  OldYears := Src.OldYears;
  WarnUsedPct := Src.WarnUsedPct;
  ShowAlloc := Src.ShowAlloc;
  Landscape := Src.Landscape;
  Style := Src.Style;
  CsvSep := Src.CsvSep;
end;

procedure TReportProfile.LoadFromIni(Ini: TCustomIniFile; const Sec: string);
var
  s: string;
begin
  Name := Ini.ReadString(Sec, 'Name', Name);
  Title := Ini.ReadString(Sec, 'Title', Title);
  Org := Ini.ReadString(Sec, 'Org', Org);
  Author := Ini.ReadString(Sec, 'Author', Author);
  LogoFile := Ini.ReadString(Sec, 'LogoFile', LogoFile);
  Notes := StringReplace(Ini.ReadString(Sec, 'Notes', ''), '\n', LineEnding, [rfReplaceAll]);
  SecDrive := Ini.ReadBool(Sec, 'SecDrive', SecDrive);
  SecSummary := Ini.ReadBool(Sec, 'SecSummary', SecSummary);
  SecAdvice := Ini.ReadBool(Sec, 'SecAdvice', SecAdvice);
  SecTree := Ini.ReadBool(Sec, 'SecTree', SecTree);
  SecTreemap := Ini.ReadBool(Sec, 'SecTreemap', SecTreemap);
  SecTopDirs := Ini.ReadBool(Sec, 'SecTopDirs', SecTopDirs);
  SecTopFiles := Ini.ReadBool(Sec, 'SecTopFiles', SecTopFiles);
  SecTypes := Ini.ReadBool(Sec, 'SecTypes', SecTypes);
  SecAge := Ini.ReadBool(Sec, 'SecAge', SecAge);
  SecDenied := Ini.ReadBool(Sec, 'SecDenied', SecDenied);
  SecUnits := Ini.ReadBool(Sec, 'SecUnits', SecUnits);
  SecCross := Ini.ReadBool(Sec, 'SecCross', SecCross or SecUnits);   // hồ sơ cũ có nhóm dữ liệu → bật sẵn
  SecCompare := Ini.ReadBool(Sec, 'SecCompare', SecCompare);
  SecTrend := Ini.ReadBool(Sec, 'SecTrend', SecTrend);
  SecOwners := Ini.ReadBool(Sec, 'SecOwners', SecOwners);
  SecManifest := Ini.ReadBool(Sec, 'SecManifest', SecManifest);
  Clean := Ini.ReadBool(Sec, 'Clean', Clean);
  Subtitle := Ini.ReadString(Sec, 'Subtitle', '');
  DocNo := Ini.ReadString(Sec, 'DocNo', '');
  DocDate := Ini.ReadString(Sec, 'DocDate', '');
  Recipient := Ini.ReadString(Sec, 'Recipient', '');
  Classif := Ini.ReadString(Sec, 'Classif', '');
  Footer := Ini.ReadString(Sec, 'Footer', '');
  DateFmt := Ini.ReadInteger(Sec, 'DateFmt', 0);
  HideTech := Ini.ReadBool(Sec, 'HideTech', False);
  Units := Ini.ReadString(Sec, 'Units', Units);
  UnitsRest := Ini.ReadBool(Sec, 'UnitsRest', UnitsRest);
  UnitsNet := Ini.ReadBool(Sec, 'UnitsNet', UnitsNet);
  // hồ sơ mặc định đã lưu từ bản trước (chưa có khoá): "Theo phòng ban" / "Tóm tắt cho lãnh đạo" → chỉ các nhóm dữ liệu
  if not Ini.ValueExists(Sec, 'UnitScope') and (SameText(Name, _('Theo phòng ban')) or SameText(Name, 'Theo phòng ban') or {noi18n}
    SameText(Name, _('Tóm tắt cho lãnh đạo')) or SameText(Name, 'Tóm tắt cho lãnh đạo')) then {noi18n}
    UnitScope := True;
  UnitScope := Ini.ReadBool(Sec, 'UnitScope', UnitScope);
  SplitBy := Max(0, Min(2, Ini.ReadInteger(Sec, 'SplitBy', SplitBy)));
  SplitSummary := Ini.ReadBool(Sec, 'SplitSummary', SplitSummary);
  SplitOneFile := Ini.ReadBool(Sec, 'SplitOneFile', SplitOneFile);
  SecPerm := Ini.ReadBool(Sec, 'SecPerm', SecPerm);
  PermDepth := Ini.ReadInteger(Sec, 'PermDepth', PermDepth);
  PermProfile := Ini.ReadString(Sec, 'PermProfile', PermProfile);
  TreeDepth := Ini.ReadInteger(Sec, 'TreeDepth', TreeDepth);
  TreeMinPct := StrToFloatDef(Ini.ReadString(Sec, 'TreeMinPct', ''), TreeMinPct, VNFmt);
  TopDirs := Ini.ReadInteger(Sec, 'TopDirs', TopDirs);
  TopFiles := Ini.ReadInteger(Sec, 'TopFiles', TopFiles);
  TopTypes := Ini.ReadInteger(Sec, 'TopTypes', TopTypes);
  OldYears := Ini.ReadInteger(Sec, 'OldYears', OldYears);
  WarnUsedPct := Ini.ReadInteger(Sec, 'WarnUsedPct', WarnUsedPct);
  ShowAlloc := Ini.ReadBool(Sec, 'ShowAlloc', ShowAlloc);
  Landscape := Ini.ReadBool(Sec, 'Landscape', Landscape);
  StyleLoad(Ini, Sec, Style);
  s := Ini.ReadString(Sec, 'CsvSep', CsvSep);
  if s = 'tab' then
    CsvSep := #9
  else if s <> '' then
    CsvSep := s[1];
end;

procedure TReportProfile.SaveToIni(Ini: TCustomIniFile; const Sec: string);
begin
  Ini.WriteString(Sec, 'Name', Name);
  Ini.WriteString(Sec, 'Title', Title);
  Ini.WriteString(Sec, 'Org', Org);
  Ini.WriteString(Sec, 'Author', Author);
  Ini.WriteString(Sec, 'LogoFile', LogoFile);
  Ini.WriteString(Sec, 'Notes', StringReplace(StringReplace(Notes, #13#10, '\n', [rfReplaceAll]), #10, '\n', [rfReplaceAll]));
  Ini.WriteBool(Sec, 'SecDrive', SecDrive);
  Ini.WriteBool(Sec, 'SecSummary', SecSummary);
  Ini.WriteBool(Sec, 'SecAdvice', SecAdvice);
  Ini.WriteBool(Sec, 'SecTree', SecTree);
  Ini.WriteBool(Sec, 'SecTreemap', SecTreemap);
  Ini.WriteBool(Sec, 'SecTopDirs', SecTopDirs);
  Ini.WriteBool(Sec, 'SecTopFiles', SecTopFiles);
  Ini.WriteBool(Sec, 'SecTypes', SecTypes);
  Ini.WriteBool(Sec, 'SecAge', SecAge);
  Ini.WriteBool(Sec, 'SecDenied', SecDenied);
  Ini.WriteBool(Sec, 'SecUnits', SecUnits);
  Ini.WriteBool(Sec, 'SecCross', SecCross);
  Ini.WriteBool(Sec, 'SecCompare', SecCompare);
  Ini.WriteBool(Sec, 'SecTrend', SecTrend);
  Ini.WriteBool(Sec, 'SecOwners', SecOwners);
  Ini.WriteBool(Sec, 'SecManifest', SecManifest);
  Ini.WriteBool(Sec, 'Clean', Clean);
  Ini.WriteString(Sec, 'Subtitle', Subtitle);
  Ini.WriteString(Sec, 'DocNo', DocNo);
  Ini.WriteString(Sec, 'DocDate', DocDate);
  Ini.WriteString(Sec, 'Recipient', Recipient);
  Ini.WriteString(Sec, 'Classif', Classif);
  Ini.WriteString(Sec, 'Footer', Footer);
  Ini.WriteInteger(Sec, 'DateFmt', DateFmt);
  Ini.WriteBool(Sec, 'HideTech', HideTech);
  Ini.WriteString(Sec, 'Units', Units);
  Ini.WriteBool(Sec, 'UnitsRest', UnitsRest);
  Ini.WriteBool(Sec, 'UnitsNet', UnitsNet);
  Ini.WriteBool(Sec, 'UnitScope', UnitScope);
  Ini.WriteInteger(Sec, 'SplitBy', SplitBy);
  Ini.WriteBool(Sec, 'SplitSummary', SplitSummary);
  Ini.WriteBool(Sec, 'SplitOneFile', SplitOneFile);
  Ini.WriteBool(Sec, 'SecPerm', SecPerm);
  Ini.WriteInteger(Sec, 'PermDepth', PermDepth);
  Ini.WriteString(Sec, 'PermProfile', PermProfile);
  Ini.WriteInteger(Sec, 'TreeDepth', TreeDepth);
  Ini.WriteString(Sec, 'TreeMinPct', FormatFloat('0.##', TreeMinPct, VNFmt));
  Ini.WriteInteger(Sec, 'TopDirs', TopDirs);
  Ini.WriteInteger(Sec, 'TopFiles', TopFiles);
  Ini.WriteInteger(Sec, 'TopTypes', TopTypes);
  Ini.WriteInteger(Sec, 'OldYears', OldYears);
  Ini.WriteInteger(Sec, 'WarnUsedPct', WarnUsedPct);
  Ini.WriteBool(Sec, 'ShowAlloc', ShowAlloc);
  Ini.WriteBool(Sec, 'Landscape', Landscape);
  StyleSave(Ini, Sec, Style);
  if CsvSep = #9 then
    Ini.WriteString(Sec, 'CsvSep', 'tab')
  else
    Ini.WriteString(Sec, 'CsvSep', CsvSep);
end;

function TReportProfile.Head: TReportHead;
begin
  Result := DefaultReportHead;
  Result.Title := Title;
  Result.Subtitle := Subtitle;
  Result.DocNo := DocNo;
  Result.DocDate := DocDate;
  Result.DateFmt := DateFmt;
  Result.Recipient := Recipient;
  Result.Classif := Classif;
  Result.Org := Org;
  Result.Author := Author;
  Result.Footer := Footer;
  Result.HideTech := HideTech;
  Result.Clean := Clean;
end;

function DefaultProfile: TReportProfile;
begin
  Result := TReportProfile.Create;
end;

{ TProfileList }

constructor TProfileList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TProfileList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

procedure TProfileList.Clear;
var
  i: Integer;
begin
  for i := 0 to FItems.Count - 1 do
    TReportProfile(FItems[i]).Free;
  FItems.Clear;
end;

function TProfileList.GetItem(I: Integer): TReportProfile;
begin
  Result := TReportProfile(FItems[I]);
end;

function TProfileList.Count: Integer;
begin
  Result := FItems.Count;
end;

function TProfileList.IndexOf(const AName: string): Integer;
var
  i: Integer;
begin
  for i := 0 to FItems.Count - 1 do
    if SameText(Items[i].Name, AName) then
      Exit(i);
  Result := -1;
end;

function TProfileList.Find(const AName: string): TReportProfile;
var
  i: Integer;
begin
  i := IndexOf(AName);
  if i >= 0 then
    Exit(Items[i]);
  // hồ sơ mặc định tạo ở ngôn ngữ khác: "Tóm tắt cho lãnh đạo" ↔ "Executive summary"
  for i := 0 to FItems.Count - 1 do
    if SameText(_(Items[i].Name), AName) or SameText(Items[i].Name, _(AName)) then
      Exit(Items[i]);
  Result := nil;
end;

function TProfileList.Add(P: TReportProfile): Integer;
begin
  Result := FItems.Add(P);
end;

procedure TProfileList.Delete(I: Integer);
begin
  Items[I].Free;
  FItems.Delete(I);
end;

procedure TProfileList.AddDefaults;
var
  p: TReportProfile;
begin
  p := TReportProfile.Create;   // Chi tiết cho IT: đủ mục
  Add(p);

  p := TReportProfile.Create;
  p.Name := _('Tóm tắt cho lãnh đạo');
  p.Title := _('Báo cáo tóm tắt dung lượng lưu trữ');
  p.SecTree := True;
  p.TreeDepth := 1;
  p.TreeMinPct := 2;
  p.SecTopDirs := False;
  p.SecTopFiles := False;
  p.SecDenied := False;
  p.TopTypes := 8;
  p.ShowAlloc := False;
  p.UnitScope := True;   // lãnh đạo: chỉ các nhóm dữ liệu (mặc định * = mọi thư mục cấp 1)
  Add(p);

  p := TReportProfile.Create;
  p.Name := _('Dọn dẹp & lưu trữ');
  p.Title := _('Báo cáo dữ liệu cần dọn dẹp, lưu trữ');
  p.SecDrive := True;
  p.SecTree := False;
  p.SecTopDirs := True;
  p.TopDirs := 30;
  p.SecTopFiles := True;
  p.TopFiles := 100;
  p.SecDenied := False;
  p.OldYears := 2;
  Add(p);

  p := TReportProfile.Create;
  p.Name := _('Theo phòng ban');
  p.Title := _('Báo cáo dung lượng theo phòng ban / nhóm dữ liệu');
  p.SecUnits := True;
  p.SecCross := True;
  p.Units := '*';
  p.UnitScope := True;
  p.SecTree := False;
  p.SecTopDirs := False;
  p.SecTopFiles := True;
  p.TopFiles := 20;
  p.SecTypes := True;
  p.TopTypes := 8;
  p.SecDenied := False;
  p.ShowAlloc := False;
  Add(p);
end;

{ Hồ sơ mặc định lưu tên / tiêu đề theo ngôn ngữ lúc tạo – đổi ngôn ngữ thì hiện theo ngôn ngữ đang dùng.
  Chỉ đổi khi trùng đúng tên mặc định (tiếng Việt hoặc tiếng Anh); hồ sơ người dùng tự đặt giữ nguyên. }
const
  BuiltinText: array[0..7, 0..1] of string = (   {noi18n}
    ('Chi tiết cho IT', 'Detailed for IT'),   {noi18n}
    ('Tóm tắt cho lãnh đạo', 'Executive summary'),   {noi18n}
    ('Dọn dẹp & lưu trữ', 'Cleanup & archiving'),   {noi18n}
    ('Theo phòng ban', 'By department'),   {noi18n}
    ('Báo cáo dung lượng thư mục', 'Folder storage report'),   {noi18n}
    ('Báo cáo tóm tắt dung lượng lưu trữ', 'Storage summary report'),   {noi18n}
    ('Báo cáo dữ liệu cần dọn dẹp, lưu trữ', 'Data cleanup & archiving report'),   {noi18n}
    ('Báo cáo dung lượng theo phòng ban / nhóm dữ liệu', 'Storage report by department / data group'));   {noi18n}

function LocalBuiltin(const S: string): string;
var
  i: Integer;
begin
  for i := 0 to High(BuiltinText) do
    if SameText(S, BuiltinText[i, 0]) or SameText(S, BuiltinText[i, 1]) or SameText(S, _(BuiltinText[i, 0])) then
      Exit(_(BuiltinText[i, 0]));
  Result := S;
end;

procedure TProfileList.LoadAll;
var
  sr: TSearchRec;
  ini: TMemIniFile;
  p: TReportProfile;
  dir: string;
begin
  Clear;
  dir := ProfilesDir;
  if FindFirst(dir + '*.ini', faAnyFile, sr) = 0 then
  begin
    repeat
      ini := TMemIniFile.Create(dir + sr.Name);
      try
        p := TReportProfile.Create;
        p.LoadFromIni(ini, 'profile');
        p.Name := LocalBuiltin(p.Name);
        p.Title := LocalBuiltin(p.Title);
        if Find(p.Name) = nil then
          Add(p)
        else
          p.Free;
      finally
        ini.Free;
      end;
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;
  if Count = 0 then
  begin
    AddDefaults;
    SaveAll;
  end;
end;

procedure TProfileList.SaveAll;
var
  i: Integer;
  ini: TMemIniFile;
  dir: string;
  sr: TSearchRec;
  keep: TStringList;
  fn: string;
begin
  dir := ProfilesDir;
  ForceDirectories(dir);
  keep := TStringList.Create;
  try
    for i := 0 to Count - 1 do
    begin
      fn := SafeFileName(Items[i].Name) + '.ini';
      keep.Add(LowerCase(fn));
      ini := TMemIniFile.Create(dir + fn);
      try
        ini.Clear;
        Items[i].SaveToIni(ini, 'profile');
        IniSaveAtomic(ini);
      finally
        ini.Free;
      end;
    end;
    // xoá file hồ sơ đã bị xoá khỏi danh sách
    if FindFirst(dir + '*.ini', faAnyFile, sr) = 0 then
    begin
      repeat
        if keep.IndexOf(LowerCase(sr.Name)) < 0 then
          DeleteFile(dir + sr.Name);
      until FindNext(sr) <> 0;
      FindClose(sr);
    end;
  finally
    keep.Free;
  end;
end;

{ TAppSettings }

constructor TAppSettings.Create;
begin
  inherited Create;
  Recent := TStringList.Create;
  View := TStringList.Create;
  ShowFiles := True;
  ShellMenu := True;
  Threads := 0;
  FmtHtml := True;
  FmtPdf := True;
  FmtCsv := False;
  OpenAfter := True;
  WinWidth := 1180;
  WinHeight := 760;
  WinLeft := -1;
  WinTop := -1;
  PermDepth := 3;
  PermLdap := True;
  PermHead := DefaultReportHead;
  PermHead.Title := _('Ma trận phân quyền thư mục');
  History := True;
  UiZoom := 110;
  ShowPromo := True;
  Lang := 'auto';
  DupMinSize := 500 * 1024;
  DupCache := True;
  DupSim := 85;
  DupPolicy := 'keep:7';
end;

destructor TAppSettings.Destroy;
begin
  Recent.Free;
  View.Free;
  inherited Destroy;
end;

function TAppSettings.VStr(const Key, Def: string): string;
var
  i: Integer;
begin
  i := View.IndexOfName(Key);
  if i >= 0 then
    Result := View.ValueFromIndex[i]
  else
    Result := Def;
end;

function TAppSettings.VInt(const Key: string; Def: Integer): Integer;
begin
  Result := StrToIntDef(VStr(Key, ''), Def);
end;

function TAppSettings.VBool(const Key: string; Def: Boolean): Boolean;
var
  v: string;
begin
  v := VStr(Key, '');
  if v = '' then
    Result := Def
  else
    Result := v = '1';
end;

procedure TAppSettings.SetV(const Key, Value: string);
begin
  View.Values[Key] := Value;
  if Value = '' then
    View.Values[Key] := '';
end;

procedure TAppSettings.SetVInt(const Key: string; Value: Integer);
begin
  View.Values[Key] := IntToStr(Value);
end;

procedure TAppSettings.SetVBool(const Key: string; Value: Boolean);
begin
  if Value then
    View.Values[Key] := '1'
  else
    View.Values[Key] := '0';
end;

procedure TAppSettings.Load;
var
  ini: TMemIniFile;
  i, n: Integer;
  s: string;
begin
  ini := TMemIniFile.Create(ConfigDir + 'tFolderAudit.ini');
  try
    LastPath := ini.ReadString('app', 'LastPath', '');
    ShowFiles := ini.ReadBool('app', 'ShowFiles', ShowFiles);
    ShellMenu := ini.ReadBool('app', 'ShellMenu', ShellMenu);
    Threads := ini.ReadInteger('scan', 'Threads', Threads);
    Excludes := ini.ReadString('scan', 'Excludes', Excludes);
    LastProfile := ini.ReadString('report', 'LastProfile', '');
    ExportDir := ini.ReadString('report', 'ExportDir', '');
    FmtHtml := ini.ReadBool('report', 'Html', FmtHtml);
    FmtPdf := ini.ReadBool('report', 'Pdf', FmtPdf);
    FmtCsv := ini.ReadBool('report', 'Csv', FmtCsv);
    OpenAfter := ini.ReadBool('report', 'OpenAfter', OpenAfter);
    WinLeft := ini.ReadInteger('window', 'Left', WinLeft);
    WinTop := ini.ReadInteger('window', 'Top', WinTop);
    WinWidth := ini.ReadInteger('window', 'Width', WinWidth);
    WinHeight := ini.ReadInteger('window', 'Height', WinHeight);
    WinMax := ini.ReadBool('window', 'Max', WinMax);
    History := ini.ReadBool('app', 'History', History);
    UiZoom := ini.ReadInteger('app', 'UiZoom', UiZoom);
    ShowPromo := ini.ReadBool('app', 'ShowPromo', ShowPromo);
    Lang := ini.ReadString('app', 'Lang', Lang);
    DupMinSize := ini.ReadInt64('dup', 'MinSize', DupMinSize);
    DupCat := ini.ReadString('dup', 'Cat', DupCat);
    DupKeep := ini.ReadInteger('dup', 'Keep', DupKeep);
    DupPreferDir := ini.ReadString('dup', 'PreferDir', DupPreferDir);
    DupQuarDir := ini.ReadString('dup', 'QuarDir', DupQuarDir);
    DupCache := ini.ReadBool('dup', 'Cache', DupCache);
    DupMode := ini.ReadInteger('dup', 'Mode', DupMode);
    DupSim := ini.ReadInteger('dup', 'Sim', DupSim);
    DupPolicy := ini.ReadString('dup', 'Policy', DupPolicy);
    DupAcross := ini.ReadBool('dup', 'Across', DupAcross);
    DupSort := ini.ReadInteger('dup', 'Sort', DupSort);
    ini.ReadSectionValues('view', View);
    if (UiZoom < 80) or (UiZoom > 200) then
      UiZoom := 110;
    PermDepth := ini.ReadInteger('perm', 'Depth', PermDepth);
    PermDepthAt := ini.ReadString('perm', 'DepthAt', PermDepthAt);
    PermUserMap := ini.ReadString('perm', 'UserMap', PermUserMap);
    PermSkipDirs := ini.ReadString('perm', 'SkipDirs', PermSkipDirs);
    PermSkipUsers := ini.ReadString('perm', 'SkipUsers', PermSkipUsers);
    PermColors := ini.ReadString('perm', 'Colors', PermColors);
    PermLdap := ini.ReadBool('perm', 'Ldap', PermLdap);
    PermAdmins := ini.ReadBool('perm', 'ShowAdmins', PermAdmins);
    with PermHead do
    begin
      Clean := ini.ReadBool('perm', 'Clean', Clean);
      Title := ini.ReadString('perm', 'Title', Title);
      Subtitle := ini.ReadString('perm', 'Subtitle', '');
      DocNo := ini.ReadString('perm', 'DocNo', '');
      DocDate := ini.ReadString('perm', 'DocDate', '');
      Recipient := ini.ReadString('perm', 'Recipient', '');
      Classif := ini.ReadString('perm', 'Classif', '');
      Org := ini.ReadString('perm', 'Org', '');
      Author := ini.ReadString('perm', 'Author', '');
      Footer := ini.ReadString('perm', 'Footer', '');
      DateFmt := ini.ReadInteger('perm', 'DateFmt', 0);
      HideTech := ini.ReadBool('perm', 'HideTech', False);
    end;
    Recent.Clear;
    n := ini.ReadInteger('recent', 'Count', 0);
    for i := 0 to n - 1 do
    begin
      s := ini.ReadString('recent', 'P' + IntToStr(i), '');
      if s <> '' then
        Recent.Add(s);
    end;
  finally
    ini.Free;
  end;
end;

procedure TAppSettings.Save;
var
  ini: TMemIniFile;
  i: Integer;
begin
  try
    ini := TMemIniFile.Create(ConfigDir + 'tFolderAudit.ini');
    try
      ini.WriteString('app', 'LastPath', LastPath);
      ini.EraseSection('view');
      for i := 0 to View.Count - 1 do
        if View.Names[i] <> '' then
          ini.WriteString('view', View.Names[i], View.ValueFromIndex[i]);
      ini.WriteBool('app', 'ShowFiles', ShowFiles);
      ini.WriteBool('app', 'ShellMenu', ShellMenu);
      ini.WriteInteger('scan', 'Threads', Threads);
      ini.WriteString('scan', 'Excludes', Excludes);
      ini.WriteString('report', 'LastProfile', LastProfile);
      ini.WriteString('report', 'ExportDir', ExportDir);
      ini.WriteBool('report', 'Html', FmtHtml);
      ini.WriteBool('report', 'Pdf', FmtPdf);
      ini.WriteBool('report', 'Csv', FmtCsv);
      ini.WriteBool('report', 'OpenAfter', OpenAfter);
      ini.WriteInteger('window', 'Left', WinLeft);
      ini.WriteInteger('window', 'Top', WinTop);
      ini.WriteInteger('window', 'Width', WinWidth);
      ini.WriteInteger('window', 'Height', WinHeight);
      ini.WriteBool('window', 'Max', WinMax);
      ini.WriteBool('app', 'History', History);
      ini.WriteInteger('app', 'UiZoom', UiZoom);
      ini.WriteBool('app', 'ShowPromo', ShowPromo);
      ini.WriteString('app', 'Lang', Lang);
      ini.WriteInt64('dup', 'MinSize', DupMinSize);
      ini.WriteString('dup', 'Cat', DupCat);
      ini.WriteInteger('dup', 'Keep', DupKeep);
      ini.WriteString('dup', 'PreferDir', DupPreferDir);
      ini.WriteString('dup', 'QuarDir', DupQuarDir);
      ini.WriteBool('dup', 'Cache', DupCache);
      ini.WriteInteger('dup', 'Mode', DupMode);
      ini.WriteInteger('dup', 'Sim', DupSim);
      ini.WriteString('dup', 'Policy', DupPolicy);
      ini.WriteBool('dup', 'Across', DupAcross);
      ini.WriteInteger('dup', 'Sort', DupSort);
      ini.WriteInteger('perm', 'Depth', PermDepth);
      ini.WriteString('perm', 'DepthAt', PermDepthAt);
      ini.WriteString('perm', 'UserMap', PermUserMap);
      ini.WriteString('perm', 'SkipDirs', PermSkipDirs);
      ini.WriteString('perm', 'SkipUsers', PermSkipUsers);
      ini.WriteString('perm', 'Colors', PermColors);
      ini.WriteBool('perm', 'Ldap', PermLdap);
      ini.WriteBool('perm', 'ShowAdmins', PermAdmins);
      with PermHead do
      begin
        ini.WriteBool('perm', 'Clean', Clean);
        ini.WriteString('perm', 'Title', Title);
        ini.WriteString('perm', 'Subtitle', Subtitle);
        ini.WriteString('perm', 'DocNo', DocNo);
        ini.WriteString('perm', 'DocDate', DocDate);
        ini.WriteString('perm', 'Recipient', Recipient);
        ini.WriteString('perm', 'Classif', Classif);
        ini.WriteString('perm', 'Org', Org);
        ini.WriteString('perm', 'Author', Author);
        ini.WriteString('perm', 'Footer', Footer);
        ini.WriteInteger('perm', 'DateFmt', DateFmt);
        ini.WriteBool('perm', 'HideTech', HideTech);
      end;
      ini.EraseSection('recent');
      ini.WriteInteger('recent', 'Count', Recent.Count);
      for i := 0 to Recent.Count - 1 do
        ini.WriteString('recent', 'P' + IntToStr(i), Recent[i]);
      IniSaveAtomic(ini);
    finally
      ini.Free;
    end;
  except
    // thư mục chỉ đọc – bỏ qua
  end;
end;

procedure TAppSettings.AddRecent(const P: string);
var
  i: Integer;
begin
  if P = '' then
    Exit;
  i := Recent.IndexOf(P);
  if i >= 0 then
    Recent.Delete(i);
  Recent.Insert(0, P);
  while Recent.Count > 12 do
    Recent.Delete(Recent.Count - 1);
end;

end.
