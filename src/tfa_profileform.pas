{ tFolderAudit – trình sửa bộ hồ sơ báo cáo: thêm / nhân bản / xoá hồ sơ, chọn phần báo cáo, giới hạn,
  thông tin đơn vị (tên, người lập, logo), khổ PDF, dấu phân cách CSV. Lưu vào thư mục profiles\*.ini. }
unit tfa_profileform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, Spin, Grids,
  tfa_profiles, tfa_rephead;

{ trả về tên hồ sơ đang chọn khi đóng }
function ShowProfileEditor(AOwner: TComponent; Profiles: TProfileList; const Current: string; const Root: string = ''): string;

implementation

uses
  Math, tfa_brand, tfa_ui, tfa_report, tfa_folderpick, tfa_headform, tfa_styleform, tfa_split, tfa_i18n, tfa_pro;

type
  { TProfileForm }
  TProfileForm = class(TForm)
  private
    FProfiles: TProfileList;
    FWork: TProfileList;   // bản sao để sửa, bấm Lưu mới ghi
    FCur: Integer;
    FLoading: Boolean;
    LbList: TListBox;
    BtnNew, BtnDup, BtnDel, BtnSave, BtnCancel, BtnLogo: TTfaButton;
    EdName, EdTitle, EdOrg, EdAuthor, EdLogo: TEdit;
    MmNotes: TMemo;
    ChkUnits, ChkUnitsRest, ChkUnitsNet, ChkCross, ChkCompare, ChkTrend, ChkOwners, ChkManifest, ChkClean, ChkPerm: TCheckBox;
    SpPermDepth: TSpinEdit;
    GrUnits: TStringGrid;
    BtnRowAdd, BtnRowDel, BtnPick, BtnHead, BtnStyle: TTfaButton;
    FHead: TReportHead;   // phụ đề, số hiệu, ngày, kính gửi… của hồ sơ đang sửa
    FRoot: string;
    ChkDrive, ChkSummary, ChkAdvice, ChkTree, ChkTreemap, ChkTopDirs, ChkTopFiles, ChkTypes, ChkAge, ChkDenied,
      ChkAlloc, ChkLandscape: TCheckBox;
    SpDepth, SpTopDirs, SpTopFiles, SpTopTypes, SpOld, SpWarn: TSpinEdit;
    FsMinPct: TFloatSpinEdit;
    CbSep, CbScope, CbSplit, CbSplitOut: TComboBox;
    ChkSplitSum: TCheckBox;
    procedure SplitChange(Sender: TObject);
    function Lbl(const Cap: string; X, Y: Integer; Bold: Boolean = False; AParent: TWinControl = nil): TLabel;
    function Ed(X, Y, W: Integer): TEdit;
    function Chk(const Cap: string; X, Y: Integer): TCheckBox;
    function Sp(X, Y, AMin, AMax: Integer): TSpinEdit;
    procedure RowAddClick(Sender: TObject);
    procedure RowDelClick(Sender: TObject);
    procedure PickClick(Sender: TObject);
    procedure ScopeChange(Sender: TObject);
    procedure GridButtonClick(Sender: TObject; aCol, aRow: Integer);
    procedure GridValidate(Sender: TObject; aCol, aRow: Integer; const OldValue: string; var NewValue: string);
    procedure SetUnitPath(ARow: Integer; const NewPath: string);
    procedure EnsureBlankRow;
    procedure FillList;
    procedure LoadCur;
    procedure StoreCur;
    procedure ListClick(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure DupClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure LogoClick(Sender: TObject);
    procedure HeadClick(Sender: TObject);
    procedure StyleClick(Sender: TObject);
    procedure NameChange(Sender: TObject);
    function UniqueName(const Base: string): string;
  public
    Selected: string;
    constructor CreateDlg(AOwner: TComponent; Profiles: TProfileList; const Current: string; const ARoot: string = '');
    destructor Destroy; override;
  end;

function TProfileForm.Lbl(const Cap: string; X, Y: Integer; Bold: Boolean; AParent: TWinControl): TLabel;
begin
  Result := TLabel.Create(Self);
  if AParent = nil then
    AParent := Self;
  Result.Parent := AParent;
  Result.Caption := Cap;
  Result.ShowAccelChar := False;
  Result.Left := X;
  Result.Top := Y;
  if Bold then
  begin
    Result.Font.Name := UIFontHead;
    Result.Font.Style := [fsBold];
    Result.Font.Color := ClrInk;
  end
  else
    Result.Font.Color := ClrText;
end;

function TProfileForm.Ed(X, Y, W: Integer): TEdit;
begin
  Result := TEdit.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(X, Y, W, S(26));
end;

function TProfileForm.Chk(const Cap: string; X, Y: Integer): TCheckBox;
begin
  Result := TCheckBox.Create(Self);
  Result.Parent := Self;
  Result.Caption := Cap;
  Result.SetBounds(X, Y, S(260), S(22));
end;

function TProfileForm.Sp(X, Y, AMin, AMax: Integer): TSpinEdit;
begin
  Result := TSpinEdit.Create(Self);
  Result.Parent := Self;
  Result.MinValue := AMin;
  Result.MaxValue := AMax;
  Result.SetBounds(X, Y, S(80), S(26));
end;

constructor TProfileForm.CreateDlg(AOwner: TComponent; Profiles: TProfileList; const Current: string; const ARoot: string);
var
  i, x0, x1, x2, y, lw: Integer;
  p: TReportProfile;
begin
  inherited CreateNew(AOwner, 1);
  FRoot := ARoot;
  FProfiles := Profiles;
  FWork := TProfileList.Create;
  for i := 0 to Profiles.Count - 1 do
  begin
    p := TReportProfile.Create;
    p.Assign(Profiles[i]);
    FWork.Add(p);
  end;
  Caption := _('Hồ sơ báo cáo – ') + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  ClientWidth := S(920);
  ClientHeight := S(790);
  AutoScroll := True;   // màn hình thấp vẫn cuộn được tới nút Lưu

  // cột trái: danh sách
  Lbl(_('Bộ hồ sơ'), S(16), S(14), True);
  LbList := TListBox.Create(Self);
  LbList.Parent := Self;
  LbList.SetBounds(S(16), S(38), S(220), S(440));
  LbList.OnClick := @ListClick;
  BtnNew := TTfaButton.Create(Self);
  BtnNew.Parent := Self;
  BtnNew.Icon := 'plus';
  BtnNew.Caption := _('Thêm');
  BtnNew.SetBounds(S(16), S(486), S(106), S(32));
  BtnNew.OnClick := @NewClick;
  BtnDup := TTfaButton.Create(Self);
  BtnDup.Parent := Self;
  BtnDup.Icon := 'copy';
  BtnDup.Caption := _('Nhân bản');
  BtnDup.SetBounds(S(130), S(486), S(106), S(32));
  BtnDup.OnClick := @DupClick;
  BtnDel := TTfaButton.Create(Self);
  BtnDel.Parent := Self;
  BtnDel.Icon := 'trash-2';
  BtnDel.Caption := _('Xoá hồ sơ');
  BtnDel.SetBounds(S(16), S(524), S(220), S(32));
  BtnDel.OnClick := @DelClick;

  // cột phải: thông tin
  x0 := S(260);
  lw := S(110);
  x1 := x0 + lw;
  y := S(14);
  Lbl(_('Thông tin'), x0, y, True);
  Inc(y, S(26));
  Lbl(_('Tên hồ sơ'), x0, y + S(4));
  EdName := Ed(x1, y, S(470));
  EdName.OnChange := @NameChange;
  Inc(y, S(32));
  Lbl(_('Tiêu đề'), x0, y + S(4));
  EdTitle := Ed(x1, y, S(316));
  BtnHead := TTfaButton.Create(Self);
  BtnHead.Parent := Self;
  BtnHead.Icon := 'pencil';
  BtnHead.Caption := _('Số hiệu, ngày…');
  BtnHead.Hint := _('Phụ đề / kỳ báo cáo, số hiệu, ngày báo cáo, kính gửi, mức độ mật, chân trang, ẩn thông tin kỹ thuật');
  BtnHead.ShowHint := True;
  BtnHead.SetBounds(x1 + S(324), y - S(2), S(146), S(30));
  BtnHead.OnClick := @HeadClick;
  Inc(y, S(32));
  Lbl(_('@org|Đơn vị'), x0, y + S(4));
  EdOrg := Ed(x1, y, S(220));
  Lbl(_('Người lập'), x1 + S(232), y + S(4));
  EdAuthor := Ed(x1 + S(310), y, S(160));
  Inc(y, S(32));
  Lbl(_('Logo đơn vị'), x0, y + S(4));
  EdLogo := Ed(x1, y, S(370));
  BtnLogo := TTfaButton.Create(Self);
  BtnLogo.Parent := Self;
  BtnLogo.Icon := 'image';
  BtnLogo.Caption := _('Chọn…');
  BtnLogo.SetBounds(x1 + S(378), y - S(2), S(92), S(30));
  BtnLogo.OnClick := @LogoClick;
  Inc(y, S(32));
  Lbl(_('Ghi chú cuối'), x0, y + S(4));
  MmNotes := TMemo.Create(Self);
  MmNotes.Parent := Self;
  MmNotes.SetBounds(x1, y, S(470), S(46));
  MmNotes.ScrollBars := ssAutoVertical;

  Inc(y, S(58));
  x2 := x0 + S(310);
  Lbl(_('Phần báo cáo'), x0, y, True);
  Lbl(_('Giới hạn'), x2, y, True);
  Inc(y, S(26));
  ChkDrive := Chk(_('Tổng quan ổ đĩa'), x0, y);
  Lbl(_('Cảnh báo ổ dùng trên (%)'), x2, y + S(3));
  SpWarn := Sp(x2 + S(220), y, 50, 100);
  Inc(y, S(28));
  ChkSummary := Chk(_('Tóm tắt (số liệu chính)'), x0, y);
  Lbl(_('Số cấp cây thư mục'), x2, y + S(3));
  SpDepth := Sp(x2 + S(220), y, 1, 12);
  Inc(y, S(28));
  ChkAdvice := Chk(_('Nhận xét && khuyến nghị'), x0, y);
  Lbl(_('Bỏ thư mục nhỏ hơn (% tổng)'), x2, y + S(3));
  FsMinPct := TFloatSpinEdit.Create(Self);
  FsMinPct.Parent := Self;
  FsMinPct.DecimalPlaces := 1;
  FsMinPct.MinValue := 0;
  FsMinPct.MaxValue := 50;
  FsMinPct.Increment := 0.5;
  FsMinPct.SetBounds(x2 + S(220), y, S(80), S(26));
  Inc(y, S(28));
  ChkTree := Chk(_('Cây thư mục'), x0, y);
  Inc(y, S(28));
  ChkTreemap := Chk(_('Bản đồ dung lượng (treemap)'), x0, y);
  ChkTreemap.Hint := _('Mỗi ô là một thư mục, diện tích theo dung lượng – nhìn là thấy ngay chỗ chiếm nhiều');
  ChkTreemap.ShowHint := True;
  Lbl(_('Số thư mục lớn nhất'), x2, y + S(3));
  SpTopDirs := Sp(x2 + S(220), y, 5, 500);
  Inc(y, S(28));
  ChkTopDirs := Chk(_('Thư mục chứa nhiều dữ liệu nhất'), x0, y);
  Lbl(_('Số file lớn nhất'), x2, y + S(3));
  SpTopFiles := Sp(x2 + S(220), y, 5, 1000);
  Inc(y, S(28));
  ChkTopFiles := Chk(_('File lớn nhất'), x0, y);
  Lbl(_('Số loại file'), x2, y + S(3));
  SpTopTypes := Sp(x2 + S(220), y, 5, 200);
  Inc(y, S(28));
  ChkTypes := Chk(_('Theo loại file'), x0, y);
  Lbl(_('File cũ hơn (năm) → lưu trữ'), x2, y + S(3));
  SpOld := Sp(x2 + S(220), y, 1, 20);
  Inc(y, S(28));
  ChkAge := Chk(_('Theo tuổi file'), x0, y);
  Lbl(_('Dấu phân cách CSV'), x2, y + S(3));
  CbSep := TComboBox.Create(Self);
  CbSep.Parent := Self;
  CbSep.Style := csDropDownList;
  CbSep.Items.Add('; (Excel VN)');
  CbSep.Items.Add(_(', (dấu phẩy)'));
  CbSep.Items.Add('Tab');
  CbSep.SetBounds(x2 + S(220), y, S(130), S(26));
  Inc(y, S(28));
  ChkDenied := Chk(_('Thư mục không đọc được'), x0, y);
  ChkAlloc := Chk(_('Thêm cột "Trên đĩa"'), x2, y);
  Inc(y, S(28));
  ChkLandscape := Chk(_('PDF khổ ngang'), x2, y);
  ChkLandscape.Width := S(150);
  BtnStyle := TTfaButton.Create(Self);
  BtnStyle.Parent := Self;
  BtnStyle.Icon := 'palette';
  BtnStyle.Caption := _('Trình bày…');
  BtnStyle.Hint := _('Phông chữ, cỡ chữ, khổ giấy, lề, màu – xem trước trực tiếp');
  BtnStyle.ShowHint := True;
  BtnStyle.SetBounds(x2 + S(160), y - S(4), S(150), S(30));
  BtnStyle.OnClick := @StyleClick;
  ChkCompare := Chk(_('So sánh với lần quét trước'), x0, y);
  ChkCompare.Hint := _('Mỗi lần quét xong, tFolderAudit lưu một bản tóm tắt trên máy này để lần sau so sánh tăng / giảm.');
  ChkCompare.ShowHint := True;
  Inc(y, S(26));
  ChkTrend := Chk(StringReplace(_('Xu hướng dung lượng & dự báo đầy ổ'), '&', '&&', []), x0, y);
  ChkTrend.Hint := _('Biểu đồ dung lượng qua các lần quét (tối đa 180 ngày) và dự báo ngày ổ đĩa đầy theo tốc độ tăng.');
  ChkTrend.ShowHint := True;
  ChkOwners := Chk(_('Dung lượng theo chủ sở hữu (chậm)'), x2, y);
  ChkOwners.Hint := _('Đọc chủ sở hữu (Owner) của TỪNG FILE – mỗi file một lần gọi API: thư mục lớn / ổ mạng có thể mất nhiều phút.') + LineEnding +
    _('Báo cáo thêm bảng: chủ sở hữu · số file · dung lượng · tài khoản đã bị xoá. Chỉ đọc, không sửa gì.');
  ChkOwners.ShowHint := True;
  Inc(y, S(26));
  ChkManifest := Chk(_('Kèm danh mục SHA-256 (rất chậm)') + ProSuffix, x0, y);
  ChkManifest.Hint := _('Ghi thêm <tên>_sha256.csv và <tên>.sha256 cạnh báo cáo: mã băm SHA-256 của TỪNG FILE (đọc toàn bộ nội dung – rất chậm với dữ liệu lớn).') + LineEnding + ProTag;
  ChkManifest.ShowHint := True;

  // nhóm dữ liệu
  Inc(y, S(40));
  Lbl(_('Nhóm dữ liệu (phòng ban…)'), x0, y, True);
  ChkUnits := Chk(_('Thêm phần "Theo nhóm dữ liệu"'), x2, y - S(2));
  Inc(y, S(24));
  Lbl(_('Bảng ánh xạ: thư mục (tính từ thư mục được quét, * = mọi thư mục con) → tên hiển thị trên báo cáo → nhóm.'), x0, y).Font.Color := ClrMuted;
  Inc(y, S(18));
  Lbl(_('Tên và khối không bắt buộc. Các nhóm dữ liệu cùng khối được gom thêm một bảng (VD Khối Văn phòng).'), x0, y).Font.Color := ClrMuted;
  Inc(y, S(22));
  GrUnits := TStringGrid.Create(Self);
  GrUnits.Parent := Self;
  GrUnits.FixedCols := 0;
  GrUnits.Columns.Add.Title.Caption := _('Thư mục (VD Kế toán, Kinh doanh\*) – bấm … để chọn');
  GrUnits.Columns[0].ButtonStyle := cbsEllipsis;
  GrUnits.Columns.Add.Title.Caption := _('Tên hiển thị');
  GrUnits.Columns.Add.Title.Caption := _('Khối');
  GrUnits.RowCount := 2;
  GrUnits.FixedRows := 1;
  GrUnits.Options := GrUnits.Options + [goEditing, goTabs, goAlwaysShowEditor, goColSizing] - [goRangeSelect];
  GrUnits.DefaultRowHeight := S(24);
  GrUnits.SetBounds(x0, y, ClientWidth - x0 - S(16), S(116));
  GrUnits.Columns[0].Width := S(290);
  GrUnits.Columns[1].Width := S(190);
  GrUnits.Columns[2].Width := GrUnits.ClientWidth - S(484);
  GrUnits.OnButtonClick := @GridButtonClick;
  GrUnits.OnValidateEntry := @GridValidate;
  Inc(y, S(122));
  BtnRowAdd := TTfaButton.Create(Self);
  BtnRowAdd.Parent := Self;
  BtnRowAdd.Icon := 'plus';
  BtnRowAdd.Caption := _('Thêm dòng');
  BtnRowAdd.SetBounds(x0, y, S(120), S(28));
  BtnRowAdd.OnClick := @RowAddClick;
  BtnRowDel := TTfaButton.Create(Self);
  BtnRowDel.Parent := Self;
  BtnRowDel.Icon := 'x';
  BtnRowDel.Caption := _('Xoá dòng');
  BtnRowDel.SetBounds(x0 + S(128), y, S(110), S(28));
  BtnRowDel.OnClick := @RowDelClick;
  BtnPick := TTfaButton.Create(Self);
  BtnPick.Parent := Self;
  BtnPick.Icon := 'folder-plus';
  BtnPick.Caption := _('Chọn thư mục…');
  BtnPick.Hint := _('Chọn một hoặc nhiều thư mục từ cây thư mục – tên hiển thị tự lấy theo tên thư mục');
  BtnPick.ShowHint := True;
  BtnPick.SetBounds(x0 + S(246), y, S(150), S(28));
  BtnPick.OnClick := @PickClick;
  ChkUnitsRest := Chk(_('Thêm dòng "Phần còn lại"'), x0 + S(410), y + S(4));
  ChkUnitsRest.Hint := _('Dữ liệu không thuộc nhóm dữ liệu nào – để tổng các dòng = 100%');
  ChkUnitsRest.ShowHint := True;
  Inc(y, S(34));
  ChkUnitsNet := Chk(_('Trừ nhóm con khỏi nhóm cha (VD Kế toán và Kế toán\Hoá đơn)'), x0, y);
  ChkUnitsNet.Hint := _('Bật: mỗi byte chỉ tính cho một nhóm dữ liệu – tổng các dòng = 100%. Tắt: nhóm cha tính cả thư mục như Properties của Windows.');
  ChkUnitsNet.ShowHint := True;
  Inc(y, S(30));
  Lbl(_('Phạm vi báo cáo'), x0, y + S(3), True);
  CbScope := TComboBox.Create(Self);
  CbScope.Parent := Self;
  CbScope.Style := csDropDownList;
  CbScope.Items.Add(_('Toàn bộ thư mục đã quét'));
  CbScope.Items.Add(_('Chỉ các nhóm dữ liệu đã ánh xạ'));
  CbScope.SetBounds(x0 + S(150), y, S(260), S(26));
  CbScope.Hint := _('Chỉ các nhóm dữ liệu: mọi mục của báo cáo (tóm tắt, cây thư mục, file lớn, loại / tuổi file, nhận xét…) chỉ tính') +
    LineEnding + _('trên thư mục của các nhóm dữ liệu, đường dẫn ghi theo tên hiển thị; phần ngoài phạm vi chỉ ghi một dòng đối chiếu.') +
    LineEnding + _('Màn hình sau khi quét vẫn hiện đầy đủ.');
  CbScope.ShowHint := True;
  CbScope.OnChange := @ScopeChange;
  Inc(y, S(32));
  // xuất tách theo nhóm dữ liệu
  Lbl(_('Tách báo cáo'), x0, y + S(3), True);
  CbSplit := TComboBox.Create(Self);
  CbSplit.Parent := Self;
  CbSplit.Style := csDropDownList;
  SplitModeItems(CbSplit.Items);
  CbSplit.SetBounds(x0 + S(150), y, S(260), S(26));
  CbSplit.Hint := _('Mỗi phần chỉ gồm thư mục của nhóm dữ liệu (kể cả nhóm con bên trong): dung lượng & phân quyền của riêng nhóm dữ liệu đó');
  CbSplit.ShowHint := True;
  CbSplit.OnChange := @SplitChange;
  ChkSplitSum := Chk(_('Kèm báo cáo tổng hợp'), x0 + S(420), y + S(4));
  ChkSplitSum.Width := S(230);
  Inc(y, S(32));
  Lbl(_('Cách xuất khi tách'), x0, y + S(3));
  CbSplitOut := TComboBox.Create(Self);
  CbSplitOut.Parent := Self;
  CbSplitOut.Style := csDropDownList;
  SplitOutItems(CbSplitOut.Items);
  CbSplitOut.SetBounds(x0 + S(150), y, S(500), S(26));
  CbSplitOut.Hint := _('Một file: phần tổng quan có mục lục kèm số trang; mỗi nhóm dữ liệu bắt đầu ở trang mới – in / gửi riêng từng phần được');
  CbSplitOut.ShowHint := True;
  CbSplitOut.OnChange := @SplitChange;
  Inc(y, S(32));
  ChkCross := Chk(_('Phân tích nhiều chiều (× loại file, × tuổi file)'), x0, y);
  ChkCross.Hint := _('Bảng chéo: nhóm dữ liệu (hoặc thư mục cấp 1) × nhóm loại file, × nhóm tuổi file');
  ChkCross.ShowHint := True;
  ChkClean := Chk(_('Báo cáo sạch (không ghi tên, logo tFolderAudit)'), x2, y);
  ChkClean.Hint := _('Bỏ logo, tên, khẩu hiệu và chân trang "Tạo bởi tFolderAudit" – chỉ giữ logo & tên đơn vị của bạn.');
  ChkClean.ShowHint := True;
  Inc(y, S(30));
  ChkPerm := Chk(_('Dung lượng && phân quyền'), x0, y);
  ChkPerm.Width := S(300);
  ChkPerm.Hint := _('Đọc danh sách quyền (chỉ đọc) theo hồ sơ phân quyền đang chọn ở thẻ Phân quyền, ghép với dung lượng:') + LineEnding +
    _('dữ liệu nhóm chung (Everyone…) ghi / đọc được, ai ghi được thư mục từng nhóm dữ liệu, số tài khoản đọc / ghi từng thư mục.');
  ChkPerm.ShowHint := True;
  Lbl(_('Đọc quyền tới (level)'), x2, y + S(3));
  SpPermDepth := Sp(x2 + S(220), y, 2, 6);

  Inc(y, S(40));
  if ClientHeight < y + S(60) then ClientHeight := y + S(60);
  BtnCancel := TTfaButton.Create(Self);
  BtnCancel.Parent := Self;
  BtnCancel.Caption := _('Huỷ');
  BtnCancel.SetBounds(ClientWidth - S(126), ClientHeight - S(52), S(110), S(36));
  BtnCancel.OnClick := @CancelClick;
  BtnSave := TTfaButton.Create(Self);
  BtnSave.Parent := Self;
  BtnSave.Kind := bkPrimary;
  BtnSave.Upper := True;
  BtnSave.Icon := 'save';
  BtnSave.Caption := _('Lưu hồ sơ');
  BtnSave.SetBounds(ClientWidth - S(286), ClientHeight - S(52), S(150), S(36));
  // cỡ chữ lớn / màn hình thấp: giới hạn theo màn hình, phần còn lại cuộn
  if Height > Screen.WorkAreaHeight - S(30) then
  begin
    y := ClientHeight;
    Height := Screen.WorkAreaHeight - S(30);
    AutoScroll := False;
    VertScrollBar.Range := y;
    VertScrollBar.Visible := True;
  end;
  BtnSave.OnClick := @SaveClick;

  FCur := -1;
  FillList;
  i := FWork.IndexOf(Current);
  if i < 0 then
    i := 0;
  if FWork.Count > 0 then
  begin
    LbList.ItemIndex := i;
    FCur := i;
    LoadCur;
  end;
end;

destructor TProfileForm.Destroy;
begin
  FWork.Free;
  inherited Destroy;
end;

procedure TProfileForm.FillList;
var
  i, k: Integer;
begin
  k := LbList.ItemIndex;
  LbList.Items.BeginUpdate;
  try
    LbList.Items.Clear;
    for i := 0 to FWork.Count - 1 do
      LbList.Items.Add(FWork[i].Name);
  finally
    LbList.Items.EndUpdate;
  end;
  if (k >= 0) and (k < LbList.Count) then
    LbList.ItemIndex := k;
end;

procedure TProfileForm.RowAddClick(Sender: TObject);
begin
  GrUnits.RowCount := GrUnits.RowCount + 1;
  GrUnits.Row := GrUnits.RowCount - 1;
  GrUnits.Col := 0;
  GrUnits.SetFocus;
end;

function UnitBaseName(const P: string): string;
var
  t: string;
  k: Integer;
begin
  t := CleanUnitPath(P);
  if (Length(t) >= 1) and (t[Length(t)] = '*') then
    Exit('');   // nhóm dữ liệu "X\*" = nhiều thư mục con, tên lấy theo từng thư mục
  k := LastDelimiter('\', t);
  Result := Copy(t, k + 1, MaxInt);
end;

procedure TProfileForm.EnsureBlankRow;
begin
  if Trim(GrUnits.Cells[0, GrUnits.RowCount - 1]) <> '' then
    GrUnits.RowCount := GrUnits.RowCount + 1;
end;

{ đặt thư mục cho dòng; tên hiển thị trống hoặc còn là tên tự động cũ → lấy theo tên thư mục mới }
procedure TProfileForm.SetUnitPath(ARow: Integer; const NewPath: string);
var
  old, t: string;
begin
  old := GrUnits.Cells[0, ARow];
  t := Trim(GrUnits.Cells[1, ARow]);
  GrUnits.Cells[0, ARow] := NewPath;
  if (t = '') or (t = UnitBaseName(old)) then
    GrUnits.Cells[1, ARow] := UnitBaseName(NewPath);
  EnsureBlankRow;
end;

procedure TProfileForm.GridValidate(Sender: TObject; aCol, aRow: Integer; const OldValue: string; var NewValue: string);
var
  t: string;
begin
  if (aCol <> 0) or (NewValue = OldValue) then
    Exit;
  t := Trim(GrUnits.Cells[1, aRow]);
  if (t = '') or (t = UnitBaseName(OldValue)) then
    GrUnits.Cells[1, aRow] := UnitBaseName(NewValue);
  if Trim(NewValue) <> '' then
    EnsureBlankRow;
end;

procedure TProfileForm.GridButtonClick(Sender: TObject; aCol, aRow: Integer);
var
  sl: TStringList;
begin
  if (aCol <> 0) or (aRow < 1) then
    Exit;
  sl := TStringList.Create;
  try
    if PickUnitFolders(Self, FRoot, False, sl) then
    begin
      GrUnits.EditorMode := False;
      SetUnitPath(aRow, sl[0]);
    end;
  finally
    sl.Free;
  end;
end;

procedure TProfileForm.SplitChange(Sender: TObject);
begin
  CbSplitOut.Enabled := CbSplit.ItemIndex > 0;
  // một file: phần tổng quan luôn có
  ChkSplitSum.Enabled := (CbSplit.ItemIndex > 0) and (CbSplitOut.ItemIndex = 0);
end;

procedure TProfileForm.ScopeChange(Sender: TObject);
begin
  // phạm vi = chỉ các nhóm dữ liệu: phần ngoài nhóm dữ liệu chỉ ghi một dòng đối chiếu, không có dòng "Phần còn lại"
  ChkUnitsRest.Enabled := CbScope.ItemIndex = 0;
end;

procedure TProfileForm.PickClick(Sender: TObject);
var
  sl: TStringList;
  i, k, r: Integer;
  dup: Boolean;
begin
  sl := TStringList.Create;
  try
    if not PickUnitFolders(Self, FRoot, True, sl) then
      Exit;
    GrUnits.EditorMode := False;
    for i := 0 to sl.Count - 1 do
    begin
      dup := False;
      for k := 1 to GrUnits.RowCount - 1 do
        if SameText(CleanUnitPath(GrUnits.Cells[0, k]), CleanUnitPath(sl[i])) then
          dup := True;
      if dup then
        Continue;
      r := GrUnits.RowCount - 1;   // dòng trống cuối
      if Trim(GrUnits.Cells[0, r]) <> '' then
      begin
        GrUnits.RowCount := GrUnits.RowCount + 1;
        r := GrUnits.RowCount - 1;
      end;
      SetUnitPath(r, sl[i]);
    end;
    EnsureBlankRow;
  finally
    sl.Free;
  end;
end;

procedure TProfileForm.RowDelClick(Sender: TObject);
begin
  if GrUnits.Row < 1 then
    Exit;
  if GrUnits.RowCount > 2 then
    GrUnits.DeleteRow(GrUnits.Row)
  else
  begin
    GrUnits.Cells[0, 1] := '';
    GrUnits.Cells[1, 1] := '';
    GrUnits.Cells[2, 1] := '';
  end;
end;

procedure TProfileForm.LoadCur;
var
  p: TReportProfile;
  map: TUnitMapArray;
  k: Integer;
begin
  if (FCur < 0) or (FCur >= FWork.Count) then
    Exit;
  FLoading := True;
  try
    p := FWork[FCur];
    EdName.Text := p.Name;
    EdTitle.Text := p.Title;
    EdOrg.Text := p.Org;
    EdAuthor.Text := p.Author;
    EdLogo.Text := p.LogoFile;
    MmNotes.Text := p.Notes;
    ChkDrive.Checked := p.SecDrive;
    ChkSummary.Checked := p.SecSummary;
    ChkAdvice.Checked := p.SecAdvice;
    ChkTree.Checked := p.SecTree;
    ChkTreemap.Checked := p.SecTreemap;
    ChkTopDirs.Checked := p.SecTopDirs;
    ChkTopFiles.Checked := p.SecTopFiles;
    ChkTypes.Checked := p.SecTypes;
    ChkAge.Checked := p.SecAge;
    ChkDenied.Checked := p.SecDenied;
    ChkUnits.Checked := p.SecUnits;
    ChkUnitsRest.Checked := p.UnitsRest;
    ChkUnitsNet.Checked := p.UnitsNet;
    CbScope.ItemIndex := Ord(p.UnitScope);
    ScopeChange(nil);
    CbSplit.ItemIndex := p.SplitBy;
    CbSplitOut.ItemIndex := Ord(p.SplitOneFile);
    ChkSplitSum.Checked := p.SplitSummary;
    SplitChange(nil);
    ChkCross.Checked := p.SecCross;
    ChkPerm.Checked := p.SecPerm;
    SpPermDepth.Value := p.PermDepth;   // ô số tự giới hạn 2..6
    ChkCompare.Checked := p.SecCompare;
    ChkTrend.Checked := p.SecTrend;
    ChkOwners.Checked := p.SecOwners;
    ChkManifest.Checked := p.SecManifest;
    ChkClean.Checked := p.Clean;
    FHead := p.Head;
    map := ParseUnitSpec(p.Units);
    GrUnits.RowCount := Length(map) + 2;   // luôn có 1 dòng trống cuối để nhập
    for k := 0 to GrUnits.RowCount - 2 do
    begin
      GrUnits.Cells[0, k + 1] := '';
      GrUnits.Cells[1, k + 1] := '';
      GrUnits.Cells[2, k + 1] := '';
    end;
    for k := 0 to High(map) do
    begin
      GrUnits.Cells[0, k + 1] := map[k].Path;
      GrUnits.Cells[1, k + 1] := map[k].Title;
      GrUnits.Cells[2, k + 1] := map[k].Group;
    end;
    ChkAlloc.Checked := p.ShowAlloc;
    ChkLandscape.Checked := p.Landscape;
    SpDepth.Value := p.TreeDepth;
    FsMinPct.Value := p.TreeMinPct;
    SpTopDirs.Value := p.TopDirs;
    SpTopFiles.Value := p.TopFiles;
    SpTopTypes.Value := p.TopTypes;
    SpOld.Value := p.OldYears;
    SpWarn.Value := p.WarnUsedPct;
    case p.CsvSep of
      ',': CbSep.ItemIndex := 1;
      #9: CbSep.ItemIndex := 2;
    else
      CbSep.ItemIndex := 0;
    end;
  finally
    FLoading := False;
  end;
end;

procedure TProfileForm.StoreCur;
var
  p: TReportProfile;
  map: TUnitMapArray;
  k: Integer;
begin
  if (FCur < 0) or (FCur >= FWork.Count) then
    Exit;
  p := FWork[FCur];
  if Trim(EdName.Text) <> '' then
    p.Name := Trim(EdName.Text);
  p.Title := EdTitle.Text;
  p.Org := EdOrg.Text;
  p.Author := EdAuthor.Text;
  p.LogoFile := EdLogo.Text;
  p.Notes := MmNotes.Text;
  p.SecDrive := ChkDrive.Checked;
  p.SecSummary := ChkSummary.Checked;
  p.SecAdvice := ChkAdvice.Checked;
  p.SecTree := ChkTree.Checked;
  p.SecTreemap := ChkTreemap.Checked;
  p.SecTopDirs := ChkTopDirs.Checked;
  p.SecTopFiles := ChkTopFiles.Checked;
  p.SecTypes := ChkTypes.Checked;
  p.SecAge := ChkAge.Checked;
  p.SecDenied := ChkDenied.Checked;
  p.SecUnits := ChkUnits.Checked;
  p.UnitsRest := ChkUnitsRest.Checked;
  p.UnitsNet := ChkUnitsNet.Checked;
  p.UnitScope := CbScope.ItemIndex = 1;
  p.SplitBy := Max(0, CbSplit.ItemIndex);
  p.SplitOneFile := CbSplitOut.ItemIndex = 1;
  p.SplitSummary := ChkSplitSum.Checked;
  p.SecCross := ChkCross.Checked;
  p.SecPerm := ChkPerm.Checked;
  p.PermDepth := SpPermDepth.Value;
  p.SecCompare := ChkCompare.Checked;
  p.SecTrend := ChkTrend.Checked;
  p.SecOwners := ChkOwners.Checked;
  p.SecManifest := ChkManifest.Checked;
  p.Clean := ChkClean.Checked;
  p.Subtitle := FHead.Subtitle;
  p.DocNo := FHead.DocNo;
  p.DocDate := FHead.DocDate;
  p.DateFmt := FHead.DateFmt;
  p.Recipient := FHead.Recipient;
  p.Classif := FHead.Classif;
  p.Footer := FHead.Footer;
  p.HideTech := FHead.HideTech;
  map := nil;
  for k := 1 to GrUnits.RowCount - 1 do
    if Trim(GrUnits.Cells[0, k]) <> '' then
    begin
      SetLength(map, Length(map) + 1);
      // bỏ ký tự phân cách của cú pháp khỏi tên / nhóm
      map[High(map)].Path := Trim(GrUnits.Cells[0, k]);
      map[High(map)].Title := StringReplace(StringReplace(StringReplace(Trim(GrUnits.Cells[1, k]), ';', ',', [rfReplaceAll]),
        '|', '/', [rfReplaceAll]), '=', '-', [rfReplaceAll]);
      map[High(map)].Group := StringReplace(StringReplace(Trim(GrUnits.Cells[2, k]), ';', ',', [rfReplaceAll]),
        '|', '/', [rfReplaceAll]);
    end;
  p.Units := BuildUnitSpec(map);
  p.ShowAlloc := ChkAlloc.Checked;
  p.Landscape := ChkLandscape.Checked;
  p.TreeDepth := SpDepth.Value;
  p.TreeMinPct := FsMinPct.Value;
  p.TopDirs := SpTopDirs.Value;
  p.TopFiles := SpTopFiles.Value;
  p.TopTypes := SpTopTypes.Value;
  p.OldYears := SpOld.Value;
  p.WarnUsedPct := SpWarn.Value;
  case CbSep.ItemIndex of
    1: p.CsvSep := ',';
    2: p.CsvSep := #9;
  else
    p.CsvSep := ';';
  end;
end;

procedure TProfileForm.StyleClick(Sender: TObject);
begin
  if FCur < 0 then
    Exit;
  StoreCur;   // xem trước theo đúng các mục đang chọn
  if EditReportStyle(Self, FWork[FCur], nil) then
    LoadCur;
end;

procedure TProfileForm.ListClick(Sender: TObject);
begin
  if LbList.ItemIndex = FCur then
    Exit;
  StoreCur;
  FCur := LbList.ItemIndex;
  FillList;
  LbList.ItemIndex := FCur;
  LoadCur;
end;

procedure TProfileForm.NameChange(Sender: TObject);
begin
  if FLoading or (FCur < 0) or (Trim(EdName.Text) = '') then
    Exit;
  FWork[FCur].Name := Trim(EdName.Text);
  LbList.Items[FCur] := FWork[FCur].Name;
end;

function TProfileForm.UniqueName(const Base: string): string;
var
  n: Integer;
begin
  Result := Base;
  n := 2;
  while FWork.IndexOf(Result) >= 0 do
  begin
    Result := Base + ' ' + IntToStr(n);
    Inc(n);
  end;
end;

procedure TProfileForm.NewClick(Sender: TObject);
var
  p: TReportProfile;
begin
  StoreCur;
  p := TReportProfile.Create;
  p.Name := UniqueName(_('Hồ sơ mới'));
  FCur := FWork.Add(p);
  FillList;
  LbList.ItemIndex := FCur;
  LoadCur;
  EdName.SetFocus;
  EdName.SelectAll;
end;

procedure TProfileForm.DupClick(Sender: TObject);
var
  p: TReportProfile;
begin
  if FCur < 0 then
    Exit;
  StoreCur;
  p := TReportProfile.Create;
  p.Assign(FWork[FCur]);
  p.Name := UniqueName(FWork[FCur].Name + _(' (bản sao)'));
  FCur := FWork.Add(p);
  FillList;
  LbList.ItemIndex := FCur;
  LoadCur;
end;

procedure TProfileForm.DelClick(Sender: TObject);
begin
  if FCur < 0 then
    Exit;
  if FWork.Count <= 1 then
  begin
    MessageDlg(AppName, _('Cần giữ lại ít nhất một hồ sơ.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if QuestionDlg(_('Xoá hồ sơ'), _('Xoá hồ sơ "') + FWork[FCur].Name + '"?', mtConfirmation,
    [mrYes, _('Xoá'), mrCancel, _('Huỷ'), 'IsDefault'], 0) <> mrYes then
    Exit;
  FWork.Delete(FCur);
  if FCur >= FWork.Count then
    FCur := FWork.Count - 1;
  FillList;
  LbList.ItemIndex := FCur;
  LoadCur;
end;

procedure TProfileForm.HeadClick(Sender: TObject);
var
  h: TReportHead;
begin
  h := FHead;
  h.Title := EdTitle.Text;
  h.Org := EdOrg.Text;
  h.Author := EdAuthor.Text;
  h.Clean := ChkClean.Checked;
  if not EditReportHead(Self, h, FRoot) then
    Exit;
  FHead := h;
  EdTitle.Text := h.Title;
  EdOrg.Text := h.Org;
  EdAuthor.Text := h.Author;
  ChkClean.Checked := h.Clean;
end;

procedure TProfileForm.LogoClick(Sender: TObject);
var
  dlg: TOpenDialog;
begin
  dlg := TOpenDialog.Create(Self);
  try
    dlg.Title := _('Chọn logo đơn vị');
    dlg.Filter := _('Ảnh PNG / JPG|*.png;*.jpg;*.jpeg|Mọi file|*.*');
    if dlg.Execute then
      EdLogo.Text := dlg.FileName;
  finally
    dlg.Free;
  end;
end;

procedure TProfileForm.SaveClick(Sender: TObject);
var
  i, j: Integer;
  p: TReportProfile;
begin
  StoreCur;
  for i := 0 to FWork.Count - 1 do
    for j := i + 1 to FWork.Count - 1 do
      if SameText(FWork[i].Name, FWork[j].Name) then
      begin
        MessageDlg(AppName, _('Hai hồ sơ trùng tên: "') + FWork[i].Name + _('". Hãy đổi tên một hồ sơ.'), mtWarning,
          [mbOK], 0);
        Exit;
      end;
  FProfiles.Clear;
  for i := 0 to FWork.Count - 1 do
  begin
    p := TReportProfile.Create;
    p.Assign(FWork[i]);
    FProfiles.Add(p);
  end;
  try
    FProfiles.SaveAll;
  except
    on E: Exception do
      MessageDlg(AppName, _('Không lưu được hồ sơ: ') + E.Message, mtError, [mbOK], 0);
  end;
  if FCur >= 0 then
    Selected := FWork[FCur].Name;
  ModalResult := mrOk;
end;

procedure TProfileForm.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function ShowProfileEditor(AOwner: TComponent; Profiles: TProfileList; const Current: string; const Root: string): string;
var
  f: TProfileForm;
begin
  Result := Current;
  f := TProfileForm.CreateDlg(AOwner, Profiles, Current, Root);
  try
    if f.ShowModal = mrOk then
      Result := f.Selected;
  finally
    f.Free;
  end;
end;

end.
