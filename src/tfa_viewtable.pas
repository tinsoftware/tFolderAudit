{ tFolderAudit – bảng "như đang hiển thị" của một thẻ (cột đang hiện, theo thứ tự đang xếp,
  dòng đang hiện sau khi lọc / mở rộng) để xuất CSV / HTML / PDF. Không phụ thuộc giao diện. }
unit tfa_viewtable;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TViewTable = class
  public
    Title: string;              // tên thẻ / bảng
    RootPath: string;           // thư mục đã quét (đầu & chân trang)
    Notes: TStringList;         // dòng mô tả dưới tiêu đề (đường dẫn, lúc quét, bộ lọc…)
    Caps: array of string;
    Rights: array of Boolean;   // cột căn phải (số)
    Widths: array of Integer;   // độ rộng trên màn hình (px) – tỉ lệ cột khi in
    Rows: array of TStringArray;
    Depth: array of Integer;    // cấp trong cây (0 = gốc) – thụt lề cột đầu
    Tree: Boolean;              // bảng dạng cây
    FCount: Integer;            // số dòng thật (Rows / Depth cấp phát dư)
    constructor Create;
    destructor Destroy; override;
    procedure AddCol(const Cap: string; W: Integer; Right: Boolean);
    procedure AddRow(const Cells: TStringArray; ALevel: Integer);
    function RowCount: Integer;
    function ColCount: Integer;
  end;

procedure WriteTableCsv(T: TViewTable; const FileName: string; Sep: Char);
procedure WriteTableHtml(T: TViewTable; const FileName, Org: string; Clean: Boolean);

implementation

uses
  StrUtils, tfa_fmt, tfa_brand, tfa_i18n;

constructor TViewTable.Create;
begin
  inherited Create;
  Notes := TStringList.Create;
end;

destructor TViewTable.Destroy;
begin
  Notes.Free;
  inherited Destroy;
end;

procedure TViewTable.AddCol(const Cap: string; W: Integer; Right: Boolean);
begin
  SetLength(Caps, Length(Caps) + 1);
  Caps[High(Caps)] := Cap;
  SetLength(Widths, Length(Caps));
  Widths[High(Widths)] := W;
  SetLength(Rights, Length(Caps));
  Rights[High(Rights)] := Right;
end;

procedure TViewTable.AddRow(const Cells: TStringArray; ALevel: Integer);
begin
  if FCount >= Length(Rows) then
  begin
    SetLength(Rows, 256 + FCount * 2);
    SetLength(Depth, Length(Rows));
  end;
  Rows[FCount] := Cells;
  Depth[FCount] := ALevel;
  Inc(FCount);
end;

function TViewTable.RowCount: Integer;
begin
  Result := FCount;
end;

function TViewTable.ColCount: Integer;
begin
  Result := Length(Caps);
end;

function CsvCell(const S: string; Sep: Char): string;
begin
  if (Pos(Sep, S) > 0) or (Pos('"', S) > 0) or (Pos(#10, S) > 0) or (Pos(#13, S) > 0) then
    Result := '"' + StringReplace(S, '"', '""', [rfReplaceAll]) + '"'
  else
    Result := S;
end;

procedure SaveText(const S, FileName: string);
var
  fs: TFileStream;
begin
  fs := TFileStream.Create(FileName, fmCreate);
  try
    if S <> '' then
      fs.WriteBuffer(S[1], Length(S));
  finally
    fs.Free;
  end;
end;

procedure WriteTableCsv(T: TViewTable; const FileName: string; Sep: Char);
var
  sb: TStringList;
  i, j: Integer;
  ln: string;
begin
  sb := TStringList.Create;
  try
    ln := '';
    if T.Tree then
      ln := CsvCell(_('Cấp'), Sep) + Sep;
    for j := 0 to High(T.Caps) do
      ln := ln + IfThen(j > 0, Sep) + CsvCell(T.Caps[j], Sep);
    sb.Add(ln);
    for i := 0 to T.RowCount - 1 do
    begin
      ln := '';
      if T.Tree then
        ln := IntToStr(T.Depth[i]) + Sep;
      for j := 0 to High(T.Caps) do
        if j <= High(T.Rows[i]) then
          ln := ln + IfThen(j > 0, Sep) + CsvCell(T.Rows[i][j], Sep)
        else
          ln := ln + IfThen(j > 0, Sep);
      sb.Add(ln);
    end;
    // BOM UTF-8: Excel mở đúng tiếng Việt
    SaveText(#$EF#$BB#$BF + sb.Text, FileName);
  finally
    sb.Free;
  end;
end;

procedure WriteTableHtml(T: TViewTable; const FileName, Org: string; Clean: Boolean);
var
  h: TStringList;
  i, j, tot: Integer;
  cls, s: string;
begin
  h := TStringList.Create;
  try
    tot := 0;
    for j := 0 to High(T.Widths) do
      Inc(tot, T.Widths[j]);
    if tot <= 0 then
      tot := 1;
    h.Add('<!DOCTYPE html><html lang="' + IfThen(CurLang = 'en', 'en', 'vi') + '"><head><meta charset="utf-8">');
    h.Add('<meta name="viewport" content="width=device-width,initial-scale=1">');
    h.Add('<title>' + HtmlEsc(T.Title) + IfThen(not Clean, ' – ' + AppName) + '</title>');
    h.Add('<style>');
    h.Add('body{font-family:"Exo 2","Segoe UI",Arial,sans-serif;color:#1E293B;margin:0;background:#F8FAFC}');
    h.Add('.band{background:#0F172A;color:#fff;padding:12px 20px;font:700 20px "Chakra Petch","Segoe UI",sans-serif}');
    h.Add('.band b{color:#FACC15}.band span{color:#3B82F6}.band i{font:400 12px "Exo 2",sans-serif;color:#94A3B8;display:block;font-style:normal}');
    h.Add('main{padding:16px 20px}h1{font:700 22px "Chakra Petch","Segoe UI",sans-serif;margin:4px 0 6px}');
    h.Add('.note{color:#64748B;font-size:13px;margin:2px 0}');
    h.Add('table{border-collapse:collapse;width:100%;background:#fff;margin-top:12px;font-size:13px}');
    h.Add('th{position:sticky;top:0;background:#E2E8F0;color:#475569;text-align:left;padding:6px 8px;font-weight:600}');
    h.Add('td{padding:4px 8px;border-bottom:1px solid #E2E8F0;white-space:nowrap}tr:nth-child(even) td{background:#F8FAFC}');
    h.Add('.r{text-align:right;font-variant-numeric:tabular-nums}.d0 td:first-child{font-weight:700}');
    h.Add('footer{color:#94A3B8;font-size:12px;padding:12px 20px}');
    h.Add('@media print{.band{-webkit-print-color-adjust:exact;print-color-adjust:exact}th{position:static}}');
    h.Add('</style></head><body>');
    if not Clean then
      h.Add('<div class="band"><b>t</b><span>' + HtmlEsc(AppNameRest) + '</span><i>' + HtmlEsc(_(AppTagline)) +
        '</i></div>')
    else if Org <> '' then
      h.Add('<div class="band">' + HtmlEsc(Org) + '</div>');
    h.Add('<main><h1>' + HtmlEsc(T.Title) + '</h1>');
    for i := 0 to T.Notes.Count - 1 do
      h.Add('<p class="note">' + HtmlEsc(T.Notes[i]) + '</p>');
    h.Add('<table><thead><tr>');
    for j := 0 to High(T.Caps) do
      h.Add('<th' + IfThen(T.Rights[j], ' class="r"') + ' style="width:' +
        FormatFloat('0.#', 100 * T.Widths[j] / tot, DefaultFormatSettings) + '%">' + HtmlEsc(T.Caps[j]) + '</th>');
    h.Add('</tr></thead><tbody>');
    for i := 0 to T.RowCount - 1 do
    begin
      if T.Tree then
        cls := ' class="d' + IntToStr(T.Depth[i]) + '"'
      else
        cls := '';
      s := '<tr' + cls + '>';
      for j := 0 to High(T.Caps) do
      begin
        if j > High(T.Rows[i]) then
        begin
          s := s + '<td></td>';
          Continue;
        end;
        if T.Rights[j] then
          s := s + '<td class="r">'
        else if (j = 0) and T.Tree and (T.Depth[i] > 0) then
          s := s + '<td style="padding-left:' + IntToStr(8 + 18 * T.Depth[i]) + 'px">'
        else
          s := s + '<td>';
        s := s + HtmlEsc(T.Rows[i][j]) + '</td>';
      end;
      h.Add(s + '</tr>');
    end;
    h.Add('</tbody></table></main>');
    s := Format(_('%s dòng'), [FmtInt(T.RowCount)]) + ' · ' + FormatDateTime('dd/mm/yyyy hh:nn', Now);
    if not Clean then
      s := s + ' · ' + _('Tạo bởi ') + AppName + ' ' + AppVersion + ' · tinsoftware';
    h.Add('<footer>' + HtmlEsc(s) + '</footer></body></html>');
    SaveText(h.Text, FileName);
  finally
    h.Free;
  end;
end;

end.
