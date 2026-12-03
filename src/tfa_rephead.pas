{ tFolderAudit – thông tin đầu / cuối báo cáo do người dùng tuỳ chỉnh (dùng chung cho báo cáo dung lượng & phân quyền):
  tiêu đề, phụ đề / kỳ báo cáo, số hiệu, ngày báo cáo, kính gửi, mức độ mật, đơn vị, người lập, chân trang.
  Mẫu dùng được trong các ô chữ: {name} tên thư mục · {date} ngày · {day} {month} {year} · {quarter} quý · {host} tên máy. }
unit tfa_rephead;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TReportHead = record
    Title: string;       // tiêu đề
    Subtitle: string;    // phụ đề / kỳ báo cáo, VD "Kỳ báo cáo: Quý {quarter}/{year}"
    DocNo: string;       // số hiệu, VD "BC-{year}-01/CNTT"
    DocDate: string;     // ngày báo cáo tự nhập ('' = ngày lập báo cáo)
    DateFmt: Integer;    // kiểu ngày: 0 = dd/mm/yyyy hh:nn · 1 = dd/mm/yyyy · 2 = Ngày dd tháng mm năm yyyy
    Recipient: string;   // kính gửi
    Classif: string;     // mức độ mật / phạm vi: Nội bộ, Mật…
    Org: string;         // đơn vị
    Author: string;      // người lập
    Footer: string;      // chân trang tuỳ chỉnh
    HideTech: Boolean;   // ẩn thông tin kỹ thuật (máy, tài khoản chạy, thời gian quét, hồ sơ)
    Clean: Boolean;      // báo cáo sạch: không ghi tên, logo, chân trang tFolderAudit
  end;

const
  DATE_STYLE_COUNT = 3;   // 0 dd/mm/yyyy hh:nn · 1 dd/mm/yyyy · 2 ngày viết đầy đủ
  HEAD_CLASSIFS: array[0..3] of string = ('', 'Nội bộ', 'Hạn chế', 'Mật');
  HEAD_PLACEHOLDERS = '{name} tên thư mục · {date} ngày · {month} tháng · {quarter} quý · {year} năm · {host} tên máy';

function DefaultReportHead: TReportHead;
{ thay mẫu {name} {date} {day} {month} {year} {quarter} {host} }
function HeadExpand(const S, RootPath: string; T: TDateTime): string;
function FmtDateStyle(T: TDateTime; Style: Integer): string;
{ ngày ghi trên báo cáo: ngày tự nhập (đã thay mẫu) hoặc T theo kiểu ngày đã chọn }
function HeadDate(const H: TReportHead; const RootPath: string; T: TDateTime): string;
{ HTML: dòng số hiệu / mức mật, tiêu đề <h1>, phụ đề, kính gửi }
function HeadHtmlTop(const H: TReportHead; const RootPath: string; T: TDateTime): string;
{ HTML: các mục <span> đầu dòng thông tin: ngày báo cáo, người lập }
function HeadHtmlMeta(const H: TReportHead; const RootPath: string; T: TDateTime): string;
{ HTML: dòng chân trang tuỳ chỉnh ('' nếu không đặt) }
function HeadFooterText(const H: TReportHead; const RootPath: string; T: TDateTime): string;
{ CSS cho các phần trên }
function HeadCss: string;

implementation

uses
  StrUtils, DateUtils, tfa_sys, tfa_fmt, tfa_i18n;

function DefaultReportHead: TReportHead;
begin
  Result := Default(TReportHead);
end;

function RootName(const RootPath: string): string;
begin
  Result := ExtractFileName(ExcludeTrailingPathDelimiter(StringReplace(RootPath, '\', PathDelim, [rfReplaceAll])));
  if Result = '' then
    Result := RootPath;
end;

function HeadExpand(const S, RootPath: string; T: TDateTime): string;

  procedure R(const K, V: string);
  begin
    Result := StringReplace(Result, K, V, [rfReplaceAll, rfIgnoreCase]);
  end;

begin
  Result := _(S);   // chữ mặc định tạo ở ngôn ngữ khác (VD tiêu đề hồ sơ mặc định) → theo ngôn ngữ hiện tại
  if Pos('{', Result) = 0 then
    Exit;
  R('{name}', RootName(RootPath));
  R('{date}', FmtDateOnly(T));
  R('{day}', FormatDateTime('dd', T));
  R('{month}', FormatDateTime('mm', T));
  R('{year}', FormatDateTime('yyyy', T));
  R('{quarter}', IntToStr((MonthOf(T) - 1) div 3 + 1));
  R('{host}', MachineName);
end;

function FmtDateStyle(T: TDateTime; Style: Integer): string;
const
  EN_MONTHS: array[1..12] of string = ('January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December');
begin
  case Style of
    1: Result := FmtDateOnly(T);
    2:
      if IsVi then
        Result := 'Ngày ' + FormatDateTime('dd', T) + ' tháng ' + FormatDateTime('mm', T) + ' năm ' + FormatDateTime('yyyy', T) {noi18n}
      else
        Result := EN_MONTHS[MonthOf(T)] + ' ' + IntToStr(DayOf(T)) + ', ' + FormatDateTime('yyyy', T);   // December 3, 2026
  else
    Result := FmtDate(T);
  end;
end;

function HeadDate(const H: TReportHead; const RootPath: string; T: TDateTime): string;
begin
  if Trim(H.DocDate) <> '' then
    Result := HeadExpand(Trim(H.DocDate), RootPath, T)
  else
    Result := FmtDateStyle(T, H.DateFmt);
end;

function HeadHtmlTop(const H: TReportHead; const RootPath: string; T: TDateTime): string;
var
  no, cl: string;
begin
  Result := '';
  no := Trim(HeadExpand(H.DocNo, RootPath, T));
  cl := Trim(H.Classif);
  if (no <> '') or (cl <> '') then
    Result := '<div class="docl"><span>' + IfThen(no <> '', _('Số: <b>') + HtmlEsc(no) + '</b>') + '</span>' +
      IfThen(cl <> '', '<span class="cls">' + HtmlEsc(cl) + '</span>') + '</div>';
  Result := Result + '<h1>' + HtmlEsc(HeadExpand(H.Title, RootPath, T)) + '</h1>';
  if Trim(H.Subtitle) <> '' then
    Result := Result + '<div class="sub">' + HtmlEsc(HeadExpand(H.Subtitle, RootPath, T)) + '</div>';
  if Trim(H.Recipient) <> '' then
    Result := Result + _('<p class="to">Kính gửi: <b>') + HtmlEsc(HeadExpand(H.Recipient, RootPath, T)) + '</b></p>';
end;

function HeadHtmlMeta(const H: TReportHead; const RootPath: string; T: TDateTime): string;
begin
  Result := _('<span>Ngày báo cáo: <b>') + HtmlEsc(HeadDate(H, RootPath, T)) + '</b></span>';
  if H.Author <> '' then
    Result := Result + _('<span>Người lập: <b>') + HtmlEsc(H.Author) + '</b></span>';
end;

function HeadFooterText(const H: TReportHead; const RootPath: string; T: TDateTime): string;
begin
  Result := Trim(HeadExpand(H.Footer, RootPath, T));
end;

function HeadCss: string;
begin
  Result := '.docl{display:flex;justify-content:space-between;align-items:center;font-size:13px;color:#334155;margin:14px 0 4px}' +
    '.cls{border:1.5px solid #DC2626;color:#DC2626;font-weight:700;text-transform:uppercase;letter-spacing:.06em;' +
    'padding:2px 10px;border-radius:4px;font-size:12px}' +
    '.sub{font-size:15px;color:#334155;margin:-6px 0 10px;font-weight:600}' +
    '.to{margin:0 0 10px;font-size:14px}';
end;

end.
