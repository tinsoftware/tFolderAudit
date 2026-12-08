{ tFolderAudit – hướng dẫn sử dụng giao diện (trang HTML nhúng sẵn, sinh từ docs/huong-dan-su-dung.md + docs/user-guide.md
  bằng scripts/gen_cliguide.py; chọn theo ngôn ngữ giao diện). Ảnh chụp màn hình nằm ở thư mục guide\vi\, guide\en\ của gói
  portable (CI chụp trên Windows) – không có thì trang vẫn đủ chữ, chỉ bỏ khung ảnh.
  Mở bằng F1 (đúng mục của thẻ đang xem), ⓘ › Hướng dẫn sử dụng, hoặc dòng lệnh --user-guide [file.html]. Không phụ thuộc LCL. }
unit tfa_userguide;

{$mode objfpc}{$H+}

interface

{ Img = tiền tố đường dẫn ảnh ('' = bỏ ảnh); Anchor = mục mở sẵn (VD 'perm') }
function UserGuideHtml(const Img: string; const Anchor: string = ''): string;
{ ghi trang ra file (F = '' → thư mục tạm trong thư mục cấu hình); trả về đường dẫn, '' nếu lỗi }
function WriteUserGuide(const F: string; const Anchor: string = ''): string;
{ thư mục ảnh của ngôn ngữ đang dùng cạnh exe ('' nếu không có) }
function GuideImgDir: string;
{ thư mục ảnh của ngôn ngữ chọn (tiếng Việt / tiếng Anh, thiếu thì lấy bản kia) }
function GuideImgDirLang(Vi: Boolean): string;
{ bản khối cho cửa sổ hướng dẫn trong app (tfa_guideform) }
function UserGuideDoc(Vi: Boolean): string;

implementation

uses
  Classes, SysUtils, StrUtils, tfa_profiles, tfa_i18n, tfa_sys;

{$I tfa_userguide.inc}

function LangSub: string;
begin
  if IsVi then
    Result := 'vi'
  else
    Result := 'en';
end;

function UserGuideDoc(Vi: Boolean): string;
begin
  if Vi then
    Result := USER_GUIDE_DOC_VI
  else
    Result := USER_GUIDE_DOC_EN;
end;

function GuideImgDir: string;
begin
  Result := GuideImgDirLang(IsVi);
end;

function GuideImgDirLang(Vi: Boolean): string;
var
  l: array[0..2] of string;
  i: Integer;
begin
  if Vi then
    l[0] := 'vi'
  else
    l[0] := 'en';
  l[1] := 'en';
  l[2] := 'vi';
  for i := 0 to 2 do
  begin
    Result := ExeDir + 'guide' + PathDelim + l[i] + PathDelim;
    if FileExists(Result + 'tree.png') then
      Exit;
  end;
  Result := '';
end;

function FileUrl(const Path: string): string;
begin
  Result := StringReplace(Path, '\', '/', [rfReplaceAll]);
  Result := StringReplace(Result, '%', '%25', [rfReplaceAll]);
  Result := StringReplace(Result, ' ', '%20', [rfReplaceAll]);
  Result := StringReplace(Result, '#', '%23', [rfReplaceAll]);
  if Copy(Result, 1, 1) <> '/' then
    Result := '/' + Result;
  Result := 'file://' + Result;
end;

function StripFigures(const S: string): string;
var
  a, b: Integer;
begin
  Result := S;
  a := Pos('<figure>', Result);
  while a > 0 do
  begin
    b := PosEx('</figure>', Result, a);
    if b = 0 then
      Break;
    Delete(Result, a, b + Length('</figure>') - a);
    a := PosEx('<figure>', Result, a);
  end;
end;

function UserGuideHtml(const Img: string; const Anchor: string): string;
begin
  if IsVi then
    Result := USER_GUIDE_HTML_VI
  else
    Result := USER_GUIDE_HTML_EN;
  if Img = '' then
    Result := StripFigures(Result)
  else
    Result := StringReplace(Result, '{IMG}', Img, [rfReplaceAll]);
  // mở sẵn mục của thẻ đang xem (file:// không nhận #neo qua ShellExecute nên đặt bằng script)
  if Anchor <> '' then
    Result := StringReplace(Result, '</body>', '<script>location.hash="' + Anchor + '"</script></body>', []);
end;

function WriteUserGuide(const F: string; const Anchor: string): string;
var
  fs: TFileStream;
  s, img, d: string;
begin
  Result := F;
  img := '';
  if Result = '' then
  begin
    Result := ConfigDir + 'tmp' + PathDelim;
    ForceDirectories(Result);
    if IsVi then
      Result := Result + 'tFolderAudit-huong-dan-su-dung.html'
    else
      Result := Result + 'tFolderAudit-user-guide.html';
    if GuideImgDir <> '' then
      img := FileUrl(GuideImgDir);
  end
  else
  begin
    d := ExtractFilePath(ExpandFileName(Result));
    if d <> '' then
      ForceDirectories(d);
    // ghi ra file (gói portable): chỉ dùng đường dẫn tương đối tới guide\<ngôn ngữ>\ cạnh trang – mang đi đâu cũng xem được ảnh;
    // không có thư mục ảnh thì bỏ ảnh (không ghi đường dẫn tuyệt đối của máy đang chạy vào trang)
    if FileExists(d + 'guide' + PathDelim + LangSub + PathDelim + 'tree.png') then
      img := 'guide/' + LangSub + '/';
  end;
  s := UserGuideHtml(img, Anchor);
  try
    fs := TFileStream.Create(Result, fmCreate);
    try
      if s <> '' then
        fs.WriteBuffer(s[1], Length(s));
    finally
      fs.Free;
    end;
  except
    Result := '';
  end;
end;

end.
