{ tFolderAudit – phần giao diện của tKit Link (tkit_link): khởi tạo (nối tải HTTP / SHA-256 / dịch, ghi danh tFA),
  mở app tinsoftware khác (tNetKit, tVideoAuto…) và hộp thoại khi app đó chưa có trên máy:
  Tải & cài tự động · Chọn đường dẫn… · Mở trang tải · Đóng. Quy ước chung: skill tkit-link. }
unit tfa_kitlink;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tkit_link;

const
  // khả năng tFA nhận khi được app khác gọi (ghi danh + --capabilities) – thêm tham số mới thì thêm ở đây & skill tkit-link
  TFA_CAPS = 'page,access-check,recent-growth,canary,source-file,source-set,import-sources,list-sources,mcp,capabilities';

{ gọi sớm lúc khởi động (giao diện & dòng lệnh) }
procedure KitLinkInit;
{ mở app Key với tham số; chưa có → hộp thoại cài. Purpose: câu ngắn "để làm gì" hiện trong hộp thoại. }
function KitOpenApp(const Key: string; const Args: array of string; const Purpose: string): Boolean;
{ hộp thoại cài / chọn đường dẫn (không chạy app) – True nếu sau đó đã có app }
function KitInstallDialog(const Key, Purpose: string; out F: TKitFound): Boolean;
function KitChooseExe(const Key: string; out F: TKitFound): Boolean;
{ chọn thư mục để cài / chuyển app Key tới (skill tkit-link mục 6c): gợi ý Suggest, cho chọn thư mục khác; thư mục có file khác
  → hỏi cài vào thư mục con <chọn>\<Tên>. '' = huỷ }
function KitPickDir(const Key, Suggest, Title: string; AskFirst: Boolean): string;
{ Cài đặt › Ứng dụng liên kết › Di chuyển… – chuyển thư mục cài của app khác }
function KitMoveDialog(const Key: string): Boolean;
{ thư mục rác / cache mà tCleanKit dọn được → trang tCleanKit nên mở ('ai' · 'apps' · 'clean'); '' = không liên quan }
function CleanKitPageFor(const Path: string): string;
{ mở tCleanKit ở trang Page (clean · details · ai · apps · software · history · settings) }
function OpenCleanKit(const Page: string): Boolean;

implementation

uses
  {$IFNDEF TFA_CONSOLE}Forms, Controls, Dialogs, LCLIntf,{$ENDIF}
  StrUtils, tfa_i18n, tfa_brand, tfa_update, tkit_sha256;

function Tr(const S: string): string;
begin
  Result := _(S);
end;

function Http(const Url: string; Dest: TStream; out Err: string): Boolean;
begin
  Result := tfa_update.HttpGet(Url, Dest, Err);
end;

function Sha(const FileName: string): string;
begin
  Result := LowerCase(Sha256File(FileName));
end;

procedure KitLinkInit;
begin
  KitHttpGet := @Http;
  KitSha256File := @Sha;
  KitTranslate := @Tr;
  KitRegisterSelf('tfa', AppVersion, TFA_CAPS);
end;

function CleanKitPageFor(const Path: string): string;
const
  AI_DEV: array[0..17] of string = ('.ollama', 'huggingface', '.lmstudio', 'node_modules', '.npm', 'npm-cache', 'pip', '.gradle',
    '.nuget', '.m2', '.cargo', 'go-build', '__pycache__', '.cache', 'yarn', 'pnpm-store', 'docker', 'conda');   {noi18n}
  JUNK: array[0..11] of string = ('temp', 'tmp', 'cache', 'caches', 'cache2', 'code cache', 'gpucache', 'crashdumps', 'logs',
    'softwaredistribution', 'inetcache', 'thumbnails');   {noi18n}
var
  n, low: string;
begin
  Result := '';
  low := LowerCase(ExcludeTrailingPathDelimiter(Path));
  n := ExtractFileName(low);
  if (n = 'zalo') or (n = 'zalopc') or (n = 'zalo received files') or (Pos(PathDelim + 'zalopc' + PathDelim, low + PathDelim) > 0) then
    Exit('apps');
  if AnsiMatchText(n, AI_DEV) then
    Exit('ai');
  if AnsiMatchText(n, JUNK) then
    Exit('clean');
end;

function OpenCleanKit(const Page: string): Boolean;
var
  args: array of string;
begin
  args := nil;
  if Page <> '' then
  begin
    SetLength(args, 2);
    args[0] := '--page';   {noi18n}
    args[1] := Page;
  end;
  Result := KitOpenApp('tck', args,
    _('tCleanKit dọn rác hệ thống, trình duyệt, Zalo, cache AI & lập trình an toàn: xem trước từng mục, mục chưa chắc chắn vào cách ly, hoàn tác được.'));
end;

{$IFDEF TFA_CONSOLE}
function KitChooseExe(const Key: string; out F: TKitFound): Boolean;
begin
  F := Default(TKitFound);
  Result := False;
end;

function KitPickDir(const Key, Suggest, Title: string; AskFirst: Boolean): string;
begin
  Result := Suggest;
end;

function KitMoveDialog(const Key: string): Boolean;
begin
  Result := False;
end;

function KitInstallDialog(const Key, Purpose: string; out F: TKitFound): Boolean;
begin
  F := KitFind(Key);
  Result := F.Ok;
end;

function KitOpenApp(const Key: string; const Args: array of string; const Purpose: string): Boolean;
var
  f: TKitFound;
begin
  f := KitFind(Key);
  Result := f.Ok and KitLaunch(f, Args);
end;
{$ELSE}

type
  TSay = class
    procedure Say(const M: string);
  end;

procedure TSay.Say(const M: string);
begin
  Screen.Cursor := crHourGlass;
  Application.ProcessMessages;
end;

function KitChooseExe(const Key: string; out F: TKitFound): Boolean;
var
  d: TOpenDialog;
  i: Integer;
begin
  Result := False;
  F := Default(TKitFound);
  i := KitApp(Key);
  if i < 0 then
    Exit;
  d := TOpenDialog.Create(nil);
  try
    d.Title := Format(_('Chọn %s'), [KIT_APPS[i].Name]);
    {$IFDEF WINDOWS}
    d.Filter := KIT_APPS[i].Exe + '.exe|' + KIT_APPS[i].Exe + '.exe|' + _('Chương trình') + '|*.exe';
    {$ENDIF}
    if not d.Execute then
      Exit;
    if not SameText(ChangeFileExt(ExtractFileName(d.FileName), ''), KIT_APPS[i].Exe) then
    begin
      MessageDlg(Format(_('Cần chọn %s – tệp đã chọn: %s'), [KIT_APPS[i].Exe {$IFDEF WINDOWS} + '.exe'{$ENDIF},
        ExtractFileName(d.FileName)]), mtWarning, [mbOK], 0);
      Exit;
    end;
    KitSetManualPath(Key, d.FileName);
    F := KitFind(Key);
    Result := F.Ok;
  finally
    d.Free;
  end;
end;

function KitPickDir(const Key, Suggest, Title: string; AskFirst: Boolean): string;
var
  i: Integer;
  r: TModalResult;
  d: TSelectDirectoryDialog;
  dir: string;
begin
  Result := '';
  i := KitApp(Key);
  if i < 0 then
    Exit;
  dir := ExcludeTrailingPathDelimiter(Suggest);
  r := mrRetry;
  if AskFirst then
    r := QuestionDlg(KIT_APPS[i].Name, Format(_('%s – thư mục:'), [Title]) + LineEnding + LineEnding + dir, mtConfirmation,
      [mrOk, _('Dùng thư mục này'), mrRetry, _('Chọn thư mục khác…'), mrCancel, _('Huỷ')], 0);
  if r = mrCancel then
    Exit;
  if r = mrRetry then
  begin
    d := TSelectDirectoryDialog.Create(nil);
    try
      d.Title := Format(_('%s – chọn thư mục (cài thẳng vào thư mục này, không tạo thêm thư mục con)'), [Title]);
      d.InitialDir := ExtractFilePath(dir);
      d.Options := d.Options + [ofCreatePrompt];
      if not d.Execute then
        Exit;
      dir := ExcludeTrailingPathDelimiter(d.FileName);
    finally
      d.Free;
    end;
  end;
  // thư mục có file của thứ khác → đề nghị thư mục con mang tên app (tránh trộn file)
  if KitDirKind(Key, dir) = kdOther then
  begin
    r := QuestionDlg(KIT_APPS[i].Name, Format(_('Thư mục %s đã có tệp khác (không phải %s).'), [dir, KIT_APPS[i].Name]) +
      LineEnding + LineEnding + Format(_('Cài vào thư mục con %s?'), [IncludeTrailingPathDelimiter(dir) + KIT_APPS[i].Name]),
      mtConfirmation, [mrYes, Format(_('Dùng %s'), [KIT_APPS[i].Name + PathDelim]), mrNo, _('Cài thẳng vào đây'), mrCancel, _('Huỷ')], 0);
    case r of
      mrYes: dir := IncludeTrailingPathDelimiter(dir) + KIT_APPS[i].Name;
      mrNo: ;
    else
      Exit;
    end;
  end;
  Result := dir;
end;

function KitMoveDialog(const Key: string): Boolean;
var
  i: Integer;
  old, dst, err: string;
  s: TSay;
  ok: Boolean;
begin
  Result := False;
  i := KitApp(Key);
  if i < 0 then
    Exit;
  old := KitInstalledDir(Key);
  if old = '' then
  begin
    MessageDlg(Format(_('%s chưa có trên máy này.'), [KIT_APPS[i].Name]), mtInformation, [mbOK], 0);
    Exit;
  end;
  dst := KitPickDir(Key, KitSuggestNewDir(Key), Format(_('Di chuyển %s'), [KIT_APPS[i].Name]), False);
  if dst = '' then
    Exit;
  if KitDirKind(Key, dst) <> kdEmpty then
    dst := IncludeTrailingPathDelimiter(dst) + KIT_APPS[i].Name;
  if MessageDlg(Format(_('Di chuyển %s'), [KIT_APPS[i].Name]),
    Format(_('Từ: %s'), [old]) + LineEnding + Format(_('Tới: %s'), [dst]) + LineEnding + LineEnding +
    _('Chép cả thư mục (giữ cấu hình), kiểm tra đủ tệp rồi mới xoá chỗ cũ; sửa lối tắt Desktop / Start menu. Lần mở đầu ở chỗ mới, app đó tự sửa menu Explorer, lịch chạy, trợ lý AI.'),
    mtConfirmation, [mbOK, mbCancel], 0) <> mrOK then
    Exit;
  s := TSay.Create;
  try
    Screen.Cursor := crHourGlass;
    try
      ok := KitMoveApp(Key, dst, @s.Say, err);
    finally
      Screen.Cursor := crDefault;
    end;
  finally
    s.Free;
  end;
  if not ok then
  begin
    MessageDlg(Format(_('Không chuyển được %s: %s'), [KIT_APPS[i].Name, err]), mtError, [mbOK], 0);
    Exit;
  end;
  if err <> '' then
    MessageDlg(err, mtWarning, [mbOK], 0)
  else
    MessageDlg(Format(_('Đã chuyển %s tới %s.'), [KIT_APPS[i].Name, dst]), mtInformation, [mbOK], 0);
  Result := True;
end;

function KitInstallDialog(const Key, Purpose: string; out F: TKitFound): Boolean;
var
  i: Integer;
  r: TModalResult;
  msg, err, dir, cap0: string;
  s: TSay;
  ok, have: Boolean;
begin
  Result := False;
  F := Default(TKitFound);
  i := KitApp(Key);
  if i < 0 then
    Exit;
  msg := KitNotFoundText(Key, Purpose);
  have := KitInstalledDir(Key) <> '';
  if have then
    cap0 := KitDlgCaption(4)
  else
    cap0 := KitDlgCaption(0);
  {$IFDEF LINUX}
  r := QuestionDlg(KIT_APPS[i].Name, msg, mtInformation,
    [mrRetry, KitDlgCaption(1), mrAll, KitDlgCaption(2), mrCancel, KitDlgCaption(3)], 0);
  {$ELSE}
  r := QuestionDlg(KIT_APPS[i].Name, msg, mtInformation,
    [mrYes, cap0, mrRetry, KitDlgCaption(1), mrAll, KitDlgCaption(2), mrCancel, KitDlgCaption(3)], 0);
  {$ENDIF}
  case r of
    mrYes:
      begin
        // cài đè lên app đang mở: tệp bị khoá → nhắc đóng trước
        while have and KitAppRunning(Key) do
          if MessageDlg(Format(_('%s đang mở – đóng %s rồi bấm Thử lại.'), [KIT_APPS[i].Name, KIT_APPS[i].Name]),
            mtWarning, [mbRetry, mbCancel], 0) <> mrRetry then
            Exit;
        dir := KitPickDir(Key, KitSuggestDir(Key), Format(_('Cài %s'), [KIT_APPS[i].Name]), True);
        if dir = '' then
          Exit;
        s := TSay.Create;
        try
          Screen.Cursor := crHourGlass;
          try
            ok := KitInstallTo(Key, dir, @s.Say, F, err);
          finally
            Screen.Cursor := crDefault;
          end;
        finally
          s.Free;
        end;
        if not ok then
        begin
          MessageDlg(Format(_('Không cài được %s: %s'), [KIT_APPS[i].Name, err]) + LineEnding + LineEnding +
            _('Có thể tải tay ở trang tải.'), mtError, [mbOK], 0);
          Exit;
        end;
        Result := True;
      end;
    mrRetry:
      Result := KitChooseExe(Key, F);
    mrAll:
      OpenURL(KIT_APPS[i].Page);
  end;
end;

function KitOpenApp(const Key: string; const Args: array of string; const Purpose: string): Boolean;
var
  f: TKitFound;
  i: Integer;
begin
  Result := False;
  i := KitApp(Key);
  if i < 0 then
    Exit;
  f := KitFind(Key);
  if not f.Ok and not KitInstallDialog(Key, Purpose, f) then
    Exit;
  // app chưa khai khả năng (bản cũ / chưa từng chạy): mở thường, không truyền tham số mới
  if (Length(Args) > 0) and (f.Caps = '') then
    Result := KitLaunch(f, [])
  else
    Result := KitLaunch(f, Args);
  if not Result then
    MessageDlg(Format(_('Không mở được %s (%s).'), [KIT_APPS[i].Name, f.Path]), mtError, [mbOK], 0);
end;
{$ENDIF}

end.
