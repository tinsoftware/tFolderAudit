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

function KitInstallDialog(const Key, Purpose: string; out F: TKitFound): Boolean;
var
  i: Integer;
  r: TModalResult;
  msg, err: string;
  s: TSay;
  ok: Boolean;
begin
  Result := False;
  F := Default(TKitFound);
  i := KitApp(Key);
  if i < 0 then
    Exit;
  msg := KitNotFoundText(Key, Purpose);
  {$IFDEF LINUX}
  r := QuestionDlg(KIT_APPS[i].Name, msg, mtInformation,
    [mrRetry, KitDlgCaption(1), mrAll, KitDlgCaption(2), mrCancel, KitDlgCaption(3)], 0);
  {$ELSE}
  r := QuestionDlg(KIT_APPS[i].Name, msg, mtInformation,
    [mrYes, KitDlgCaption(0), mrRetry, KitDlgCaption(1), mrAll, KitDlgCaption(2), mrCancel, KitDlgCaption(3)], 0);
  {$ENDIF}
  case r of
    mrYes:
      begin
        s := TSay.Create;
        try
          Screen.Cursor := crHourGlass;
          try
            ok := KitInstall(Key, @s.Say, F, err);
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
