{ tFolderAudit – khung điều kiện của thẻ Tìm file › Theo điều kiện:
  tên / trừ tên / đuôi / thư mục chứa / dung lượng / ngày sửa / thuộc tính, bộ điều kiện có sẵn & tự lưu,
  nút Tìm và Xuất CSV. Kết quả do form chính hiện (dùng chung danh sách & menu chuột phải với File lớn nhất). }
unit tfa_findbar;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, Graphics, Dialogs, tfa_ui, tfa_find, tfa_profiles;

type
  TFindBar = class(TPanel)
  private
    FSettings: TAppSettings;
    EdName, EdNot, EdExt, EdPath, EdMin, EdMax, EdOld, EdNew, EdRaw: TEdit;
    ChkH, ChkS, ChkR, ChkO: TCheckBox;
    CbSaved: TComboBox;
    BtnSave, BtnDel, BtnFind, BtnCsv, BtnClear: TTfaButton;
    LblInfo: TLabel;
    FBuiltin: Integer;       // số bộ có sẵn ở đầu CbSaved
    FQueries: TStringList;   // giá trị tương ứng CbSaved.Items (chuỗi điều kiện)
    FLoading: Boolean;
    FOnSearch, FOnExport: TNotifyEvent;
    function Lbl(const Cap: string; X, Y: Integer): TLabel;
    function Ed(X, Y, W: Integer; const AHint: string): TEdit;
    function TextW(const T: string): Integer;
    function LE(var X: Integer; Y: Integer; const Cap: string; W: Integer; const AHint: string): TEdit;
    function Chk(var X: Integer; Y: Integer; const Cap, AHint: string): TCheckBox;
    procedure FieldChanged(Sender: TObject);
    procedure RawChanged(Sender: TObject);
    procedure SavedSelect(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure FindClick(Sender: TObject);
    procedure CsvClick(Sender: TObject);
    procedure ClearClick(Sender: TObject);
    procedure EdKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure LoadSaved;
    procedure StoreSaved;
    procedure SetFields(const Q: TFindQuery);
    function FieldsQuery(out Err: string): TFindQuery;
  public
    constructor CreateBar(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    { bộ điều kiện hiện tại; False nếu có ô nhập sai (Err) }
    function Query(out Q: TFindQuery; out Err: string): Boolean;
    procedure SetInfo(const S: string; Warn: Boolean = False);
    procedure SetQueryText(const S: string);
    property OnSearch: TNotifyEvent read FOnSearch write FOnSearch;
    property OnExport: TNotifyEvent read FOnExport write FOnExport;
  end;

implementation

uses
  LCLType, Math, StrUtils, tfa_i18n, tfa_fmt, tfa_dup;

const
  ATTR_R = $1; ATTR_H = $2; ATTR_S = $4; ATTR_O = $1000 or $400000;

constructor TFindBar.CreateBar(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
var
  x, y: Integer;
begin
  inherited Create(AOwner);
  FSettings := ASettings;
  FQueries := TStringList.Create;
  Parent := AParent;
  Align := alTop;
  BevelOuter := bvNone;
  Color := clWhite;
  Height := S(150);
  FLoading := True;
  // hàng 1: tên, trừ tên, đuôi, thư mục (xếp nối tiếp theo bề rộng chữ – cỡ chữ lớn / tiếng Anh không đè nhau)
  y := S(8);
  x := S(8);
  EdName := LE(x, y, _('Tên file'), S(170), _('Mẫu tên, ngăn cách dấu phẩy: *.pst, bao*cao*, hop dong – không có * ? thì tìm tên chứa chuỗi'));
  EdNot := LE(x, y, _('Trừ tên'), S(130), _('Bỏ các file khớp mẫu, VD ~$*, *.tmp'));
  EdExt := LE(x, y, _('Đuôi'), S(120), _('VD pst, ost, mp4 (không cần dấu chấm); - = file không có đuôi'));
  EdPath := LE(x, y, _('Thư mục chứa'), S(170), _('Đường dẫn thư mục (tính từ thư mục đã quét) có chứa chuỗi này, VD Kế toán'));
  // hàng 2: dung lượng, ngày sửa, thuộc tính
  y := S(42);
  x := S(8);
  EdMin := LE(x, y, _('Dung lượng từ'), S(80), _('VD 100MB, 1,5GB – để trống: không giới hạn'));
  EdMax := LE(x, y, _('đến dưới'), S(80), _('VD 10GB – để trống: không giới hạn'));
  EdOld := LE(x, y, _('Sửa cách đây ≥'), S(54), _('File không sửa từ ngần này ngày trở lên (VD 1095 = 3 năm)'));
  EdNew := LE(x, y, _('ngày · hoặc trong'), S(54), _('File sửa trong ngần này ngày gần đây'));
  Dec(x, S(10));
  Lbl(_('ngày gần đây'), x, y);
  Inc(x, TextW(_('ngày gần đây')) + S(24));
  ChkH := Chk(x, y, _('Ẩn'), '');
  ChkS := Chk(x, y, _('Hệ thống'), '');
  ChkR := Chk(x, y, _('Chỉ đọc'), '');
  ChkO := Chk(x, y, _('Chỉ trên mạng'), _('File chỉ lưu trên mạng (OneDrive / SharePoint "Files On-Demand"), chưa tải về máy'));
  // hàng 3: bộ điều kiện, chuỗi điều kiện, nút
  y := S(78);
  x := S(8);
  Lbl(_('Bộ điều kiện'), x, y);
  Inc(x, TextW(_('Bộ điều kiện')) + S(8));
  CbSaved := TComboBox.Create(Self);
  CbSaved.Parent := Self;
  CbSaved.Style := csDropDownList;
  CbSaved.SetBounds(x, y - S(3), S(250), S(26));
  x := x - S(95);
  CbSaved.OnSelect := @SavedSelect;
  BtnSave := TTfaButton.Create(Self);
  BtnSave.Parent := Self;
  BtnSave.Kind := bkLight;
  BtnSave.Icon := 'save';
  BtnSave.Caption := _('Lưu…');
  BtnSave.Hint := _('Lưu bộ điều kiện hiện tại để dùng lại');
  BtnSave.ShowHint := True;
  BtnSave.SetBounds(x + S(352), y - S(5), S(80), S(30));
  BtnSave.FitWidth;
  BtnSave.OnClick := @SaveClick;
  BtnDel := TTfaButton.Create(Self);
  BtnDel.Parent := Self;
  BtnDel.Kind := bkLight;
  BtnDel.Icon := 'trash-2';
  BtnDel.IconOnly := True;
  BtnDel.Hint := _('Xoá bộ điều kiện đã lưu đang chọn');
  BtnDel.ShowHint := True;
  BtnDel.SetBounds(BtnSave.Left + BtnSave.Width + S(6), y - S(5), S(32), S(30));
  BtnDel.OnClick := @DelClick;
  x := BtnDel.Left + BtnDel.Width + S(16);
  with Lbl(_('Điều kiện'), x, y) do
  begin
    Hint := _('Dạng chữ của bộ điều kiện – dùng với dòng lệnh: --find "…"');
    Inc(x, TextW(Caption) + S(8));
  end;
  EdRaw := TEdit.Create(Self);
  EdRaw.Parent := Self;
  EdRaw.SetBounds(x, y - S(3), S(330), S(26));
  EdRaw.Hint := _('Sửa trực tiếp được. Cú pháp: name= notname= ext= path= size>= size< age>= age<= after= before= (yyyy-mm-dd) attr= noattr= (R H S A C E O L), ngăn cách dấu chấm phẩy.') +
    LineEnding + _('Dòng lệnh: tFolderAudit-cli --scan <thư mục> --find "…" --find-csv <file>');
  EdRaw.ShowHint := True;
  EdRaw.OnChange := @RawChanged;
  EdRaw.OnKeyDown := @EdKey;
  EdRaw.Anchors := [akLeft, akTop, akRight];
  BtnClear := TTfaButton.Create(Self);
  BtnClear.Parent := Self;
  BtnClear.Kind := bkLight;
  BtnClear.Icon := 'eraser';
  BtnClear.IconOnly := True;
  BtnClear.Hint := _('Xoá hết điều kiện');
  BtnClear.ShowHint := True;
  BtnClear.OnClick := @ClearClick;
  BtnFind := TTfaButton.Create(Self);
  BtnFind.Parent := Self;
  BtnFind.Kind := bkPrimary;
  BtnFind.Upper := True;
  BtnFind.Icon := 'search';
  BtnFind.Caption := _('Tìm');
  BtnFind.OnClick := @FindClick;
  BtnCsv := TTfaButton.Create(Self);
  BtnCsv.Parent := Self;
  BtnCsv.Kind := bkLight;
  BtnCsv.Icon := 'file-down';
  BtnCsv.Caption := _('Xuất…');
  BtnCsv.Hint := _('Xuất danh sách kết quả: PDF, HTML hoặc CSV (Excel)');
  BtnCsv.ShowHint := True;
  BtnCsv.OnClick := @CsvClick;
  BtnCsv.SetBounds(0, y - S(5), S(110), S(30));
  BtnCsv.FitWidth;
  BtnFind.SetBounds(0, y - S(5), S(90), S(30));
  BtnFind.FitWidth;
  BtnClear.SetBounds(0, y - S(5), S(32), S(30));
  // hàng 4: kết quả
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Self;
  LblInfo.ShowAccelChar := False;
  LblInfo.AutoSize := False;
  LblInfo.Font.Color := ClrMuted;
  LblInfo.SetBounds(S(8), S(116), S(1000), S(22));
  LblInfo.Anchors := [akLeft, akTop, akRight];
  LblInfo.Caption := _('Đặt điều kiện rồi bấm TÌM (hoặc Enter). Mọi điều kiện đã đặt phải cùng đúng. Tìm trên kết quả quét – không đọc lại ổ đĩa.');
  LoadSaved;
  FLoading := False;
  OnResize := @FieldChanged;
end;

destructor TFindBar.Destroy;
begin
  FQueries.Free;
  inherited Destroy;
end;

function TFindBar.Lbl(const Cap: string; X, Y: Integer): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := Self;
  Result.ShowAccelChar := False;
  Result.Caption := Cap;
  Result.Left := X;
  Result.Top := Y + S(2);
  Result.ShowHint := True;
end;

function TFindBar.Ed(X, Y, W: Integer; const AHint: string): TEdit;
begin
  Result := TEdit.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(X, Y - S(3), W, S(26));
  Result.Hint := AHint;
  Result.ShowHint := True;
  Result.OnChange := @FieldChanged;
  Result.OnKeyDown := @EdKey;
end;

function TFindBar.TextW(const T: string): Integer;
var
  b: TBitmap;
begin
  b := TBitmap.Create;
  try
    b.SetSize(4, 4);
    b.Canvas.Font.Assign(Font);
    Result := b.Canvas.TextWidth(T);
  finally
    b.Free;
  end;
end;

function TFindBar.LE(var X: Integer; Y: Integer; const Cap: string; W: Integer; const AHint: string): TEdit;
var
  l: TLabel;
begin
  l := Lbl(Cap, X, Y);
  Inc(X, TextW(Cap) + S(8));
  Result := Ed(X, Y, W, AHint);
  Inc(X, W + S(16));
end;

function TFindBar.Chk(var X: Integer; Y: Integer; const Cap, AHint: string): TCheckBox;
begin
  Result := TCheckBox.Create(Self);
  Result.Parent := Self;
  Result.Caption := Cap;
  Result.Hint := AHint;
  Result.ShowHint := AHint <> '';
  Result.SetBounds(X, Y + S(2), TextW(Cap) + S(28), S(22));
  Result.OnClick := @FieldChanged;
  Inc(X, Result.Width + S(10));
end;

procedure TFindBar.EdKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    FindClick(Sender);
  end;
end;

function TFindBar.FieldsQuery(out Err: string): TFindQuery;
var
  t: string;
  q: TFindQuery;
  e: string;
  v: Int64;

  procedure AddErr(const S: string);
  begin
    Err := Err + IfThen(Err <> '', ' · ') + S;
  end;

begin
  Err := '';
  t := '';
  if Trim(EdName.Text) <> '' then t := t + 'name=' + Trim(EdName.Text) + '; ';
  if Trim(EdNot.Text) <> '' then t := t + 'notname=' + Trim(EdNot.Text) + '; ';
  if Trim(EdExt.Text) <> '' then t := t + 'ext=' + Trim(EdExt.Text) + '; ';
  if Trim(EdPath.Text) <> '' then t := t + 'path=' + Trim(EdPath.Text) + '; ';
  q := ParseFindQuery(t, e);
  if e <> '' then
    AddErr(e);
  if Trim(EdMin.Text) <> '' then
  begin
    v := ParseSizeText(EdMin.Text, -1);
    if v < 0 then AddErr(_('dung lượng từ')) else q.MinSize := v;
  end;
  if Trim(EdMax.Text) <> '' then
  begin
    v := ParseSizeText(EdMax.Text, -1);
    if v < 0 then AddErr(_('dung lượng đến')) else q.MaxSize := v;
  end;
  if Trim(EdOld.Text) <> '' then
  begin
    v := StrToIntDef(Trim(EdOld.Text), -1);
    if v < 0 then AddErr(_('số ngày')) else q.OlderDays := v;
  end;
  if Trim(EdNew.Text) <> '' then
  begin
    v := StrToIntDef(Trim(EdNew.Text), -1);
    if v < 0 then AddErr(_('số ngày')) else q.NewerDays := v;
  end;
  // giữ các điều kiện chỉ có ở dạng chữ (after / before / thuộc tính khác)
  q.After := 0;
  q.Before := 0;
  q.AttrAll := 0;
  if ChkH.Checked then q.AttrAll := q.AttrAll or ATTR_H;
  if ChkS.Checked then q.AttrAll := q.AttrAll or ATTR_S;
  if ChkR.Checked then q.AttrAll := q.AttrAll or ATTR_R;
  if ChkO.Checked then q.AttrAll := q.AttrAll or ATTR_O;
  Result := q;
end;

procedure TFindBar.SetFields(const Q: TFindQuery);

  function J(const A: TStringArray): string;
  var
    i: Integer;
  begin
    Result := '';
    for i := 0 to High(A) do
      Result := Result + IfThen(i > 0, ', ') + A[i];
  end;

  function Sz(V: Int64): string;
  begin
    if V < 0 then
      Result := ''
    else if (V >= 1 shl 30) and (V mod (1 shl 30) = 0) then
      Result := IntToStr(V shr 30) + 'GB'
    else if (V >= 1 shl 20) and (V mod (1 shl 20) = 0) then
      Result := IntToStr(V shr 20) + 'MB'
    else if (V >= 1024) and (V mod 1024 = 0) then
      Result := IntToStr(V shr 10) + 'KB'
    else
      Result := IntToStr(V);
  end;

begin
  FLoading := True;
  try
    EdName.Text := J(Q.Names);
    EdNot.Text := J(Q.NotNames);
    EdExt.Text := J(Q.Exts);
    EdPath.Text := Q.PathHas;
    EdMin.Text := Sz(Q.MinSize);
    EdMax.Text := Sz(Q.MaxSize);
    EdOld.Text := IfThen(Q.OlderDays >= 0, IntToStr(Q.OlderDays), '');
    EdNew.Text := IfThen(Q.NewerDays >= 0, IntToStr(Q.NewerDays), '');
    ChkH.Checked := (Q.AttrAll and ATTR_H) <> 0;
    ChkS.Checked := (Q.AttrAll and ATTR_S) <> 0;
    ChkR.Checked := (Q.AttrAll and ATTR_R) <> 0;
    ChkO.Checked := (Q.AttrAll and ATTR_O) <> 0;
  finally
    FLoading := False;
  end;
end;

procedure TFindBar.FieldChanged(Sender: TObject);
var
  q, old: TFindQuery;
  e: string;
begin
  // bố trí hàng 3 (nút bám mép phải)
  if BtnCsv <> nil then
  begin
    BtnCsv.Left := ClientWidth - S(8) - BtnCsv.Width;
    BtnFind.Left := BtnCsv.Left - S(8) - BtnFind.Width;
    BtnClear.Left := BtnFind.Left - S(8) - BtnClear.Width;
    EdRaw.Width := Max(S(120), BtnClear.Left - S(8) - EdRaw.Left);
    LblInfo.Width := ClientWidth - S(16);
  end;
  if FLoading or (Sender = Self) then
    Exit;
  q := FieldsQuery(e);
  // dạng chữ: ô nhập + phần chỉ có ở dạng chữ (after / before / noattr / thuộc tính khác) giữ nguyên
  old := ParseFindQuery(EdRaw.Text, e);
  q.After := old.After;
  q.Before := old.Before;
  q.AttrNone := old.AttrNone;
  q.AttrAll := q.AttrAll or (old.AttrAll and not LongWord(ATTR_H or ATTR_S or ATTR_R or ATTR_O));
  FLoading := True;
  try
    EdRaw.Text := FindQueryToStr(q);
  finally
    FLoading := False;
  end;
end;

procedure TFindBar.RawChanged(Sender: TObject);
var
  q: TFindQuery;
  e: string;
begin
  if FLoading then
    Exit;
  q := ParseFindQuery(EdRaw.Text, e);
  if e = '' then
  begin
    SetFields(q);
    EdRaw.Font.Color := clDefault;
  end
  else
    EdRaw.Font.Color := ClrDanger;
end;

function TFindBar.Query(out Q: TFindQuery; out Err: string): Boolean;
var
  e2: string;
begin
  // dạng chữ là nguồn chính (đủ mọi điều kiện); ô nhập sai thì báo
  FieldsQuery(Err);
  Q := ParseFindQuery(EdRaw.Text, e2);
  if e2 <> '' then
    Err := Err + IfThen(Err <> '', ' · ') + e2;
  Result := Err = '';
end;

procedure TFindBar.SetInfo(const S: string; Warn: Boolean);
begin
  LblInfo.Caption := S;
  if Warn then
    LblInfo.Font.Color := ClrWarn
  else
    LblInfo.Font.Color := ClrMuted;
end;

procedure TFindBar.SetQueryText(const S: string);
begin
  EdRaw.Text := S;   // RawChanged điền các ô
end;

procedure TFindBar.LoadSaved;
var
  n, i, k: Integer;
  v: string;

  procedure Add(const Cap, Q: string);
  begin
    CbSaved.Items.Add(Cap);
    FQueries.Add(Q);
  end;

begin
  CbSaved.Items.Clear;
  FQueries.Clear;
  Add(_('— chọn bộ điều kiện —'), '');
  Add(_('Có sẵn: Hộp thư Outlook (.pst, .ost)'), 'ext=pst,ost');
  Add(_('Có sẵn: Video ≥ 500 MB'), 'ext=mp4,mkv,avi,mov,wmv,m4v,mpg,mpeg,flv,webm; size>=500MB');
  Add(_('Có sẵn: File cũ > 3 năm, ≥ 100 MB'), 'size>=100MB; age>=1095');
  Add(_('Có sẵn: File tạm & sao lưu'), 'name=~$*,*.tmp,*.temp,*.bak,*.old,*.~*,thumbs.db');
  Add(_('Có sẵn: Ảnh đĩa & máy ảo'), 'ext=iso,img,vhd,vhdx,vmdk,ova,ovf,qcow2');
  Add(_('Có sẵn: File nén ≥ 1 GB'), 'ext=zip,rar,7z,tar,gz,tgz,bz2,xz,cab; size>=1GB');
  Add(_('Có sẵn: File thực thi & cài đặt'), 'ext=exe,msi,bat,cmd,ps1,vbs,js,jar,scr,com');
  Add(_('Có sẵn: File ẩn'), 'attr=H');
  Add(_('Có sẵn: Chỉ lưu trên mạng (OneDrive)'), 'attr=O');
  Add(_('Có sẵn: File rỗng (0 byte)'), 'size<1');
  FBuiltin := CbSaved.Items.Count;
  n := FSettings.VInt('find.n', 0);
  for i := 1 to n do
  begin
    v := FSettings.VStr('find.q.' + IntToStr(i), '');
    k := Pos('|', v);
    if k > 1 then
      Add(Copy(v, 1, k - 1), Copy(v, k + 1, MaxInt));
  end;
  CbSaved.ItemIndex := 0;
end;

procedure TFindBar.StoreSaved;
var
  i, n, old: Integer;
begin
  old := FSettings.VInt('find.n', 0);
  for i := 1 to old do
    FSettings.SetV('find.q.' + IntToStr(i), '');
  n := 0;
  for i := FBuiltin to CbSaved.Items.Count - 1 do
  begin
    Inc(n);
    FSettings.SetV('find.q.' + IntToStr(n), CbSaved.Items[i] + '|' + FQueries[i]);
  end;
  FSettings.SetVInt('find.n', n);
  FSettings.Save;
end;

procedure TFindBar.SavedSelect(Sender: TObject);
begin
  if CbSaved.ItemIndex <= 0 then
    Exit;
  SetQueryText(FQueries[CbSaved.ItemIndex]);
  FindClick(Sender);
end;

procedure TFindBar.SaveClick(Sender: TObject);
var
  nm: string;
  i: Integer;
begin
  if Trim(EdRaw.Text) = '' then
  begin
    SetInfo(_('Chưa có điều kiện nào để lưu.'), True);
    Exit;
  end;
  nm := '';
  if (CbSaved.ItemIndex >= FBuiltin) then
    nm := CbSaved.Items[CbSaved.ItemIndex];
  if not InputQuery(_('Lưu bộ điều kiện'), _('Tên bộ điều kiện:'), nm) then
    Exit;
  nm := Trim(StringReplace(nm, '|', '/', [rfReplaceAll]));
  if nm = '' then
    Exit;
  i := CbSaved.Items.IndexOf(nm);
  if i >= FBuiltin then
    FQueries[i] := Trim(EdRaw.Text)
  else
  begin
    CbSaved.Items.Add(nm);
    FQueries.Add(Trim(EdRaw.Text));
    i := CbSaved.Items.Count - 1;
  end;
  CbSaved.ItemIndex := i;
  StoreSaved;
  SetInfo(Format(_('Đã lưu bộ điều kiện "%s".'), [nm]));
end;

procedure TFindBar.DelClick(Sender: TObject);
var
  i: Integer;
begin
  i := CbSaved.ItemIndex;
  if i < FBuiltin then
  begin
    SetInfo(_('Chọn một bộ điều kiện đã lưu (không xoá được bộ có sẵn).'), True);
    Exit;
  end;
  if MessageDlg(_('Xoá bộ điều kiện'), Format(_('Xoá bộ điều kiện "%s"?'), [CbSaved.Items[i]]), mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes then
    Exit;
  CbSaved.Items.Delete(i);
  FQueries.Delete(i);
  CbSaved.ItemIndex := 0;
  StoreSaved;
end;

procedure TFindBar.FindClick(Sender: TObject);
begin
  if Assigned(FOnSearch) then
    FOnSearch(Self);
end;

procedure TFindBar.CsvClick(Sender: TObject);
begin
  if Assigned(FOnExport) then
    FOnExport(Self);
end;

procedure TFindBar.ClearClick(Sender: TObject);
begin
  EdRaw.Text := '';
  SetFields(EmptyFindQuery);
  CbSaved.ItemIndex := 0;
end;

end.
