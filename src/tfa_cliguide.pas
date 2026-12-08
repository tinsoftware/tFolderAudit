{ tFolderAudit – hướng dẫn dòng lệnh (trang HTML nhúng sẵn, sinh từ docs/huong-dan-dong-lenh.md + docs/cli-guide.md bằng
  scripts/gen_cliguide.py; chọn theo ngôn ngữ giao diện – tiếng Việt / còn lại tiếng Anh).
  Mở từ Giới thiệu › Hướng dẫn dòng lệnh, hoặc --guide [file.html]. Không phụ thuộc LCL. }
unit tfa_cliguide;

{$mode objfpc}{$H+}

interface

function CliGuideHtml: string;
{ bản khối cho cửa sổ hướng dẫn trong app (tfa_guideform) }
function CliGuideDoc(Vi: Boolean): string;
{ ghi trang hướng dẫn ra file (F = '' → thư mục tạm trong thư mục cấu hình); trả về đường dẫn, '' nếu lỗi }
function WriteCliGuide(const F: string): string;

implementation

uses
  Classes, SysUtils, tfa_profiles, tfa_i18n;

{$I tfa_cliguide.inc}

function CliGuideHtml: string;
begin
  if IsVi then
    Result := CLI_GUIDE_HTML_VI
  else
    Result := CLI_GUIDE_HTML_EN;
end;

function CliGuideDoc(Vi: Boolean): string;
begin
  if Vi then
    Result := CLI_GUIDE_DOC_VI
  else
    Result := CLI_GUIDE_DOC_EN;
end;

function WriteCliGuide(const F: string): string;
var
  fs: TFileStream;
  s: string;
begin
  Result := F;
  if Result = '' then
  begin
    Result := ConfigDir + 'tmp' + PathDelim;
    ForceDirectories(Result);
    if IsVi then
      Result := Result + 'tFolderAudit-huong-dan-dong-lenh.html'
    else
      Result := Result + 'tFolderAudit-cli-guide.html';
  end
  else if ExtractFileDir(ExpandFileName(Result)) <> '' then
    ForceDirectories(ExtractFileDir(ExpandFileName(Result)));
  s := CliGuideHtml;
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
