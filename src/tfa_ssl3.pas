{ tFolderAudit – Linux / macOS: cho OpenSSL của FPC 3.2.2 tìm cả libssl.so.3 / libcrypto.so.3.
  FPC 3.2.2 chỉ thử "libssl.so" (có khi cài gói -dev) rồi 1.1, 1.0.x… – Ubuntu 22.04+ / Debian 12+ chỉ có bản .3 nên
  "Could not initialize OpenSSL library". Chèn ".3" ngay sau tên không số phiên bản. Dùng trước opensslsockets. }
unit tfa_ssl3;

{$mode objfpc}{$H+}

interface

implementation

{$IFDEF UNIX}
uses
  openssl;

procedure AddSsl3;
var
  i: Integer;
begin
  for i := Low(DLLVersions) to High(DLLVersions) do
    if DLLVersions[i] = '.3' then
      Exit;
  for i := High(DLLVersions) downto Low(DLLVersions) + 2 do
    DLLVersions[i] := DLLVersions[i - 1];
  DLLVersions[Low(DLLVersions) + 1] := '.3';
end;

initialization
  AddSsl3;
{$ENDIF}
end.
