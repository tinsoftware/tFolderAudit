{ tFolderAudit – thẻ "Tạo thư mục" (TaoThuMuc): soạn MẪU CẤU TRÚC + DANH SÁCH, xem trước cây thư mục sẽ tạo
  (xanh = tạo mới, xám = đã có, đỏ = lỗi), tạo hàng loạt, nhật ký, hoàn tác lần tạo gần nhất. Lõi: tfa_mkdir. }
unit tfa_mkpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, Graphics, Dialogs, Forms, Menus, Types,
  laz.VirtualTrees, tfa_report, tfa_ui, tfa_mkdir;

type
  TMkGetRootFunc = function: string of object;
  TMkGetUnitsFunc = function: TUnitRowArray of object;

  { TMkPanel }

  TMkPanel = class(TPanel)
  private
    FGetRoot: TMkGetRootFunc;
    FGetUnits: TMkGetUnitsFunc;
    FPlan: TMkPlan;
    FLoading: Boolean;
    FCurName: string;
    Bar1, Bar2, LeftP, InfoBar, Note, OptBar, TplHead, DataHead, DataP: TPanel;
    CbTpl: TComboBox;
    EdRoot, EdRepl: TEdit;
    MemoTpl, MemoData: TMemo;
    ChkHeader, ChkNoAccent: TCheckBox;
    BtnSave, BtnSaveAs, BtnDel, BtnBrowse, BtnScanRoot, BtnPreview, BtnCreate, BtnMore, BtnHelp, BtnCsv,
      BtnUnits: TTfaButton;
    LblTpl, LblRoot, LblMemo, LblData, LblVars, LblInfo, LblRepl: TLabel;
    Tree: TLazVirtualStringTree;
    PopMore: TPopupMenu;
    Timer: TTimer;
    procedure BuildUI;
    procedure TakeParked;
    procedure LayoutBar1(Sender: TObject);
    procedure LayoutBar2(Sender: TObject);
    procedure LayoutOpt(Sender: TObject);
    procedure LayoutHeads(Sender: TObject);
    procedure Changed(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure TplSelect(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure SaveAsClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure BrowseClick(Sender: TObject);
    procedure ScanRootClick(Sender: TObject);
    procedure PreviewClick(Sender: TObject);
    procedure CreateClick(Sender: TObject);
    procedure MoreClick(Sender: TObject);
    procedure UndoClick(Sender: TObject);
    procedure LogDirClick(Sender: TObject);
    procedure TplDirClick(Sender: TObject);
    procedure HelpClick(Sender: TObject);
    procedure CsvClick(Sender: TObject);
    procedure UnitsClick(Sender: TObject);
    procedure TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      TextType: TVSTTextType; var CellText: String);
    procedure TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType);
    procedure TreeGetImage(Sender: TBaseVirtualTree; Node: PVirtualNode; Kind: TVTImageKind;
      Column: TColumnIndex; var Ghosted: Boolean; var ImageIndex: Integer);
    procedure TreeDblClick(Sender: TObject);
    function Options: TMkOptions;
    procedure ApplyOptions(const O: TMkOptions);
    procedure FillTemplates(const Select: string);
    procedure SaveCurrent;
    procedure LoadCurrent;
    procedure ShowPlan;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; AGetRoot: TMkGetRootFunc;
      AGetUnits: TMkGetUnitsFunc);
    destructor Destroy; override;
    procedure Preview;
    procedure Activated;
  end;

implementation

uses
  StrUtils, Math, tfa_i18n, tfa_sys, tfa_profiles, tfa_fmt, tfa_services;

type
  { giữ mẫu cấu trúc / danh sách đang soạn khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ) – tfa_services }
  TMkPark = class
    Tpl, Data, CurName: string;
  end;

const
  PARK_MK = 'mkpanel';  {noi18n}


const
  IMG_NEW = 0;
  IMG_EXISTS = 1;
  IMG_ERR = 2;

function MkLbl(AParent: TWinControl; const Cap: string; Bold: Boolean = True): TLabel;
begin
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.ShowAccelChar := False;
  Result.Caption := Cap;
  if Bold then
  begin
    Result.Font.Name := UIFontHead;
    Result.Font.Style := [fsBold];
    Result.Font.Color := ClrInk;
  end
  else
    Result.Font.Color := ClrMuted;
end;

function MkBtn(AParent: TWinControl; AKind: TBtnKind; const Cap, AIcon: string; AClick: TNotifyEvent): TTfaButton;
begin
  Result := TTfaButton.Create(AParent);
  Result.Parent := AParent;
  Result.Kind := AKind;
  Result.Caption := Cap;
  Result.Icon := AIcon;
  Result.OnClick := AClick;
  Result.ShowHint := True;
  if Cap <> '' then
    Result.FitWidth
  else
  begin
    Result.IconOnly := True;
    Result.Width := S(30);
  end;
end;

function MonoFontName: string;
begin
  {$IFDEF WINDOWS}
  Result := 'Consolas';
  {$ELSE}
  Result := 'Monospace';
  {$ENDIF}
end;

function RootFile: string;
begin
  Result := MkTemplateDir + '_thu-muc-goc.txt';
end;

{ TMkPanel }

constructor TMkPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; AGetRoot: TMkGetRootFunc;
  AGetUnits: TMkGetUnitsFunc);
begin
  inherited Create(AOwner);
  Parent := AParent;   // cần cửa sổ cha để đo chữ nút (FitWidth)
  Align := alClient;
  FGetRoot := AGetRoot;
  FGetUnits := AGetUnits;
  BevelOuter := bvNone;
  Color := clWhite;
  BuildUI;
  MkEnsureSamples;
  LoadCurrent;
  TakeParked;
end;

procedure TMkPanel.TakeParked;
var
  pk: TMkPark;
begin
  pk := TMkPark(SvcTake(PARK_MK));
  if pk = nil then
    Exit;
  FLoading := True;
  try
    MemoTpl.Text := pk.Tpl;
    MemoData.Text := pk.Data;
    FCurName := pk.CurName;
    FillTemplates(FCurName);
  finally
    FLoading := False;
    pk.Free;
  end;
  Timer.Enabled := False;
  Timer.Enabled := True;   // xem trước lại
end;

destructor TMkPanel.Destroy;
var
  pk: TMkPark;
begin
  if SvcRebuilding then
  begin
    pk := TMkPark.Create;
    pk.Tpl := MemoTpl.Text;
    pk.Data := MemoData.Text;
    pk.CurName := FCurName;
    SvcPark(PARK_MK, pk);
  end;
  if Tree <> nil then
    Tree.Clear;
  inherited Destroy;
end;

procedure TMkPanel.BuildUI;
var
  sp: TSplitter;
  mi: TMenuItem;

  procedure AddMi(const Cap, AIcon: string; AClick: TNotifyEvent);
  begin
    mi := TMenuItem.Create(PopMore);
    mi.Caption := Cap;
    mi.OnClick := AClick;
    mi.ImageIndex := AddIconToList(PopMore.Images, AIcon, 'D');
    PopMore.Items.Add(mi);
  end;

begin
  // ---- thanh 1: mẫu + các nút chính ----
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(44);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar1;
  LblTpl := MkLbl(Bar1, _('Mẫu'));
  CbTpl := TComboBox.Create(Self);
  CbTpl.Parent := Bar1;
  CbTpl.Style := csDropDownList;
  CbTpl.OnSelect := @TplSelect;
  CbTpl.Hint := _('Mẫu đã lưu (mẫu cấu trúc + danh sách + tuỳ chọn)');
  CbTpl.ShowHint := True;
  BtnSave := MkBtn(Bar1, bkLight, '', 'save', @SaveClick);
  BtnSave.Hint := _('Lưu vào mẫu đang chọn');
  BtnSaveAs := MkBtn(Bar1, bkLight, _('Lưu thành…'), 'copy-plus', @SaveAsClick);
  BtnSaveAs.Hint := _('Lưu thành mẫu mới');
  BtnDel := MkBtn(Bar1, bkLight, '', 'trash-2', @DelClick);
  BtnDel.Hint := _('Xoá mẫu đang chọn (chỉ xoá mẫu, không động tới thư mục)');
  BtnPreview := MkBtn(Bar1, bkLight, _('Xem trước'), 'eye', @PreviewClick);
  BtnPreview.Hint := _('Lập lại danh sách thư mục sẽ tạo (chạy thử – không ghi gì lên ổ)');
  BtnCreate := MkBtn(Bar1, bkPrimary, _('Tạo thư mục'), 'folder-plus', @CreateClick);
  BtnCreate.Hint := _('Tạo các thư mục mới (màu xanh) – có hỏi lại trước khi tạo');
  BtnMore := MkBtn(Bar1, bkLight, _('Hoàn tác & nhật ký'), 'undo-2', @MoreClick);
  PopMore := TPopupMenu.Create(Self);
  PopMore.Images := MakeImageList(Self, S(16));
  AddMi(_('Hoàn tác lần tạo gần nhất…'), 'undo-2', @UndoClick);
  AddMi(_('Mở thư mục nhật ký tạo thư mục'), 'folder-open', @LogDirClick);
  AddMi(_('Mở thư mục chứa các mẫu'), 'folder-cog', @TplDirClick);

  // ---- thanh 2: thư mục gốc ----
  Bar2 := TPanel.Create(Self);
  Bar2.Parent := Self;
  Bar2.Align := alTop;
  Bar2.Top := S(44);
  Bar2.Height := S(40);
  Bar2.BevelOuter := bvNone;
  Bar2.Color := clWhite;
  Bar2.OnResize := @LayoutBar2;
  LblRoot := MkLbl(Bar2, _('Tạo trong'));
  EdRoot := TEdit.Create(Self);
  EdRoot.Parent := Bar2;
  EdRoot.TextHint := _('thư mục gốc – VD \\server\DuLieu hoặc D:\PhongBan');
  EdRoot.OnChange := @Changed;
  BtnBrowse := MkBtn(Bar2, bkLight, '', 'folder-open', @BrowseClick);
  BtnBrowse.Hint := _('Chọn thư mục gốc');
  BtnScanRoot := MkBtn(Bar2, bkLight, _('Dùng thư mục đang quét'), 'folder-tree', @ScanRootClick);
  BtnScanRoot.Hint := _('Lấy đường dẫn ở ô thư mục cần quét phía trên');

  Note := TPanel.Create(Self);
  Note.Parent := Self;
  Note.Align := alBottom;
  Note.Height := S(26);
  Note.BevelOuter := bvNone;
  Note.Color := HexToColor('#F0FDF4');
  Note.Font.Color := HexToColor('#166534');
  Note.Alignment := taLeftJustify;
  Note.Caption := '   ' + _('Chỉ TẠO thư mục mới – không xoá, không đổi tên, không động tới file, không sửa phân quyền. Thư mục mới kế thừa quyền của thư mục cha (xem thẻ Phân quyền).');

  // ---- bên trái: mẫu + danh sách ----
  LeftP := TPanel.Create(Self);
  LeftP.Parent := Self;
  LeftP.Align := alLeft;
  LeftP.Width := S(460);
  LeftP.BevelOuter := bvNone;
  LeftP.Color := clWhite;
  sp := TSplitter.Create(Self);
  sp.Parent := Self;
  sp.Align := alLeft;
  sp.Left := LeftP.Width + 1;
  sp.Width := S(5);

  TplHead := TPanel.Create(Self);   // tiêu đề "Mẫu cấu trúc" + nút Cú pháp
  TplHead.Parent := LeftP;
  TplHead.Align := alTop;
  TplHead.Height := S(36);
  TplHead.BevelOuter := bvNone;
  TplHead.Color := clWhite;
  TplHead.OnResize := @LayoutHeads;
  LblMemo := MkLbl(TplHead, _('Mẫu cấu trúc'));
  BtnHelp := MkBtn(TplHead, bkLight, _('Cú pháp'), 'circle-help', @HelpClick);
  BtnHelp.Hint := _('Mỗi dòng một thư mục, thụt lề = thư mục con. Xem đủ cú pháp: biến, vòng lặp, điều kiện, sắp xếp');

  OptBar := TPanel.Create(Self);   // tuỳ chọn ở đáy
  OptBar.Parent := LeftP;
  OptBar.Align := alBottom;
  OptBar.Height := S(64);
  OptBar.BevelOuter := bvNone;
  OptBar.Color := HexToColor('#F8FAFC');
  OptBar.OnResize := @LayoutOpt;
  ChkHeader := TCheckBox.Create(Self);
  ChkHeader.Parent := OptBar;
  ChkHeader.Caption := _('Dòng đầu danh sách là tên cột');
  ChkHeader.Checked := True;
  ChkHeader.OnChange := @Changed;
  ChkNoAccent := TCheckBox.Create(Self);
  ChkNoAccent.Parent := OptBar;
  ChkNoAccent.Caption := _('Bỏ dấu tiếng Việt trong tên thư mục');
  ChkNoAccent.Hint := _('Mặc định giữ dấu (Windows hỗ trợ đầy đủ). Bật khi thư mục dùng cho phần mềm / máy cũ không đọc được dấu.');
  ChkNoAccent.ShowHint := True;
  ChkNoAccent.OnChange := @Changed;
  LblRepl := MkLbl(OptBar, _('Thay ký tự cấm \ / : * ? " < > | bằng'), False);
  EdRepl := TEdit.Create(Self);
  EdRepl.Parent := OptBar;
  EdRepl.MaxLength := 1;
  EdRepl.Text := '_';
  EdRepl.OnChange := @Changed;

  DataP := TPanel.Create(Self);   // danh sách
  DataP.Parent := LeftP;
  DataP.Align := alBottom;
  DataP.Height := S(130);
  DataP.BevelOuter := bvNone;
  DataP.Color := clWhite;
  DataHead := TPanel.Create(Self);
  DataHead.Parent := DataP;
  DataHead.Align := alTop;
  DataHead.Height := S(36);
  DataHead.BevelOuter := bvNone;
  DataHead.Color := clWhite;
  DataHead.OnResize := @LayoutHeads;
  LblData := MkLbl(DataHead, _('Danh sách'));
  BtnCsv := MkBtn(DataHead, bkLight, _('Mở CSV…'), 'file-spreadsheet', @CsvClick);
  BtnCsv.Hint := _('Đọc danh sách từ file CSV / TXT (Excel: Lưu thành CSV UTF-8)');
  BtnUnits := MkBtn(DataHead, bkLight, _('Lấy từ nhóm dữ liệu'), 'building-2', @UnitsClick);
  BtnUnits.Hint := _('Điền danh sách bằng các nhóm dữ liệu đang khai báo (cột Tên, Nhóm)');
  MemoData := TMemo.Create(Self);
  MemoData.Parent := DataP;
  MemoData.Align := alClient;
  MemoData.ScrollBars := ssAutoBoth;
  MemoData.WordWrap := False;
  MemoData.Font.Name := MonoFontName;
  MemoData.Font.Size := FS(10);
  MemoData.OnChange := @Changed;
  MemoData.Hint := _('Dán từ Excel (Ctrl+V) hoặc gõ: mỗi dòng một mục, các cột cách nhau bằng tab, ; hoặc ,');
  MemoData.ShowHint := True;
  sp := TSplitter.Create(Self);
  sp.Parent := LeftP;
  sp.Align := alBottom;
  sp.Height := S(5);

  LblVars := MkLbl(LeftP, '', False);   // gợi ý biến
  LblVars.Align := alBottom;
  LblVars.BorderSpacing.Around := S(6);
  LblVars.WordWrap := True;
  LblVars.AutoSize := True;

  MemoTpl := TMemo.Create(Self);
  MemoTpl.Parent := LeftP;
  MemoTpl.Align := alClient;
  MemoTpl.ScrollBars := ssAutoBoth;
  MemoTpl.WordWrap := False;
  MemoTpl.WantTabs := True;
  MemoTpl.Font.Name := MonoFontName;
  MemoTpl.Font.Size := FS(10);
  MemoTpl.OnChange := @Changed;
  // thứ tự xếp đáy (Top lớn = sát đáy): gợi ý biến › kéo › danh sách › tuỳ chọn
  OptBar.Top := 30000;
  DataP.Top := 20000;
  sp.Top := 19000;
  LblVars.Top := 18000;

  // ---- bên phải: xem trước ----
  InfoBar := TPanel.Create(Self);
  InfoBar.Parent := Self;
  InfoBar.Align := alTop;
  InfoBar.Top := S(90);
  InfoBar.Height := S(30);
  InfoBar.BevelOuter := bvNone;
  InfoBar.Color := HexToColor('#F8FAFC');
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := InfoBar;
  LblInfo.Align := alClient;
  LblInfo.BorderSpacing.Left := S(10);
  LblInfo.ShowAccelChar := False;
  LblInfo.Layout := tlCenter;
  LblInfo.Font.Color := ClrText;

  Tree := TLazVirtualStringTree.Create(Self);
  Tree.Parent := Self;
  Tree.Align := alClient;
  Tree.BorderStyle := bsNone;
  Tree.DefaultNodeHeight := S(24);
  Tree.Header.Height := S(28);
  Tree.Header.Options := [hoVisible, hoColumnResize, hoDblClickResize];
  Tree.Header.Font.Name := UIFontHead;
  Tree.Header.Font.Style := [fsBold];
  Tree.Header.ParentFont := False;
  Tree.Font.Name := UIFontBody;
  Tree.Font.Size := FS(9);
  Tree.TreeOptions.PaintOptions := [toThemeAware, toHotTrack, toUseExplorerTheme, toHideFocusRect];
  Tree.TreeOptions.SelectionOptions := [toFullRowSelect, toRightClickSelect];
  Tree.TreeOptions.MiscOptions := [toFullRepaintOnResize, toWheelPanning];
  Tree.Images := MakeImageList(Self, S(16));
  AddIconToList(Tree.Images, 'folder-plus', 'E');   // IMG_NEW
  AddIconToList(Tree.Images, 'folder', 'M');        // IMG_EXISTS
  AddIconToList(Tree.Images, 'folder-x', 'R');      // IMG_ERR
  with Tree.Header.Columns.Add do
  begin
    Text := _('Thư mục sẽ tạo');
    Width := S(340);
  end;
  with Tree.Header.Columns.Add do
  begin
    Text := _('Trạng thái');
    Width := S(110);
  end;
  with Tree.Header.Columns.Add do
  begin
    Text := _('Ghi chú');
    Width := S(200);
  end;
  Tree.OnGetText := @TreeGetText;
  Tree.OnPaintText := @TreePaintText;
  Tree.OnGetImageIndex := @TreeGetImage;
  Tree.OnDblClick := @TreeDblClick;
  Tree.Hint := _('Nhấp đúp: mở thư mục (nếu đã có)');
  Tree.ShowHint := True;

  Timer := TTimer.Create(Self);
  Timer.Interval := 600;
  Timer.Enabled := False;
  Timer.OnTimer := @TimerTick;
end;

procedure TMkPanel.LayoutBar1(Sender: TObject);
var
  x, y, h: Integer;
begin
  if not Bar1.HandleAllocated then
    Exit;
  h := S(28);
  y := (Bar1.Height - h) div 2;
  x := S(10);
  LblTpl.SetBounds(x, y + S(5), LblTpl.Canvas.TextWidth(LblTpl.Caption) + S(4), S(20));
  x := x + LblTpl.Width + S(6);
  CbTpl.SetBounds(x, y, S(230), h);
  x := x + CbTpl.Width + S(6);
  BtnSave.SetBounds(x, y, S(30), h);
  x := x + S(36);
  BtnSaveAs.SetBounds(x, y, BtnSaveAs.Width, h);
  x := x + BtnSaveAs.Width + S(6);
  BtnDel.SetBounds(x, y, S(30), h);
  x := Bar1.Width - S(10) - BtnMore.Width;
  BtnMore.SetBounds(x, y, BtnMore.Width, h);
  x := x - S(8) - BtnCreate.Width;
  BtnCreate.SetBounds(x, y, BtnCreate.Width, h);
  x := x - S(8) - BtnPreview.Width;
  BtnPreview.SetBounds(x, y, BtnPreview.Width, h);
end;

procedure TMkPanel.LayoutBar2(Sender: TObject);
var
  x, y, h, w: Integer;
begin
  if not Bar2.HandleAllocated then
    Exit;
  h := S(28);
  y := (Bar2.Height - h) div 2;
  x := S(10);
  LblRoot.SetBounds(x, y + S(5), LblRoot.Canvas.TextWidth(LblRoot.Caption) + S(4), S(20));
  x := x + LblRoot.Width + S(6);
  w := Bar2.Width - x - S(10) - S(36) - BtnScanRoot.Width - S(8);
  EdRoot.SetBounds(x, y, Max(S(120), w), h);
  x := EdRoot.Left + EdRoot.Width + S(6);
  BtnBrowse.SetBounds(x, y, S(30), h);
  BtnScanRoot.SetBounds(x + S(38), y, BtnScanRoot.Width, h);
end;

procedure TMkPanel.LayoutOpt(Sender: TObject);
begin
  ChkHeader.SetBounds(S(8), S(6), S(260), S(22));
  ChkNoAccent.SetBounds(S(8), S(34), S(300), S(22));
  LblRepl.SetBounds(S(270), S(9), S(150), S(20));
  LblRepl.Visible := OptBar.Width > S(420);
  EdRepl.SetBounds(OptBar.Width - S(40), S(5), S(30), S(24));
  if LblRepl.Visible then
    LblRepl.SetBounds(EdRepl.Left - LblRepl.Canvas.TextWidth(LblRepl.Caption) - S(8), S(9),
      LblRepl.Canvas.TextWidth(LblRepl.Caption) + S(4), S(20));
end;

procedure TMkPanel.LayoutHeads(Sender: TObject);
begin
  LblMemo.SetBounds(S(8), S(10), TplHead.Width - BtnHelp.Width - S(24), S(20));
  BtnHelp.SetBounds(TplHead.Width - BtnHelp.Width - S(6), S(4), BtnHelp.Width, S(28));
  LblData.SetBounds(S(8), S(10), S(100), S(20));
  BtnUnits.SetBounds(DataHead.Width - BtnUnits.Width - S(6), S(4), BtnUnits.Width, S(28));
  BtnCsv.SetBounds(BtnUnits.Left - BtnCsv.Width - S(6), S(4), BtnCsv.Width, S(28));
end;

function TMkPanel.Options: TMkOptions;
begin
  Result := DefaultMkOptions;
  Result.HasHeader := ChkHeader.Checked;
  Result.NoAccent := ChkNoAccent.Checked;
  Result.Repl := Trim(EdRepl.Text);
  if (Result.Repl = '') or (Result.Repl[1] in ['\', '/', ':', '*', '?', '"', '<', '>', '|']) then
    Result.Repl := '_';
end;

procedure TMkPanel.ApplyOptions(const O: TMkOptions);
begin
  ChkHeader.Checked := O.HasHeader;
  ChkNoAccent.Checked := O.NoAccent;
  EdRepl.Text := O.Repl;
end;

procedure TMkPanel.FillTemplates(const Select: string);
var
  i: Integer;
begin
  MkListTemplates(CbTpl.Items);
  CbTpl.ItemIndex := -1;
  for i := 0 to CbTpl.Items.Count - 1 do
    if SameText(CbTpl.Items[i], Select) then
      CbTpl.ItemIndex := i;
end;

procedure TMkPanel.SaveCurrent;
var
  L: TStringList;
begin
  if FLoading then
    Exit;
  MkSaveTemplate('_dang-soan', MemoTpl.Text, MemoData.Text, Options);
  L := TStringList.Create;
  try
    L.Add(Trim(EdRoot.Text));
    L.Add(FCurName);
    try
      L.SaveToFile(RootFile);
    except
    end;
  finally
    L.Free;
  end;
end;

procedure TMkPanel.LoadCurrent;
var
  t, d: string;
  o: TMkOptions;
  L: TStringList;
begin
  FLoading := True;
  try
    o := DefaultMkOptions;
    FCurName := '';
    if FileExists(RootFile) then
    begin
      L := TStringList.Create;
      try
        L.LoadFromFile(RootFile);
        if L.Count > 0 then
          EdRoot.Text := L[0];
        if L.Count > 1 then
          FCurName := L[1];
      finally
        L.Free;
      end;
    end;
    if not MkLoadTemplate('_dang-soan', t, d, o) then
    begin
      MkListTemplates(CbTpl.Items);
      if CbTpl.Items.Count > 0 then
      begin
        FCurName := CbTpl.Items[0];
        if CbTpl.Items.IndexOf(_('Năm mới theo phòng ban')) >= 0 then
          FCurName := _('Năm mới theo phòng ban');   // mẫu dễ hiểu nhất cho lần đầu
        MkLoadTemplate(FCurName, t, d, o);
      end;
    end;
    MemoTpl.Text := t;
    MemoData.Text := d;
    ApplyOptions(o);
    FillTemplates(FCurName);
  finally
    FLoading := False;
  end;
  Timer.Enabled := False;
  Timer.Enabled := True;
end;

procedure TMkPanel.Changed(Sender: TObject);
begin
  if FLoading then
    Exit;
  Timer.Enabled := False;
  Timer.Enabled := True;   // xem trước sau khi ngừng gõ
end;

procedure TMkPanel.TimerTick(Sender: TObject);
begin
  Timer.Enabled := False;
  SaveCurrent;
  Preview;
end;

procedure TMkPanel.Activated;
begin
  if (Trim(EdRoot.Text) = '') and Assigned(FGetRoot) and (FGetRoot() <> '') then
    EdRoot.Text := FGetRoot();
  Preview;
end;

procedure TMkPanel.Preview;
begin
  Screen.Cursor := crHourGlass;
  try
    FPlan := MkBuildPlan(Trim(EdRoot.Text), MemoTpl.Text, MemoData.Text, Options);
  finally
    Screen.Cursor := crDefault;
  end;
  ShowPlan;
end;

procedure TMkPanel.ShowPlan;
var
  s: string;
begin
  Tree.BeginUpdate;
  try
    Tree.Clear;
    Tree.RootNodeCount := Length(FPlan.Items);
  finally
    Tree.EndUpdate;
  end;
  if Length(FPlan.Msgs) > 0 then
  begin
    s := FPlan.Msgs[0];
    if Length(FPlan.Msgs) > 1 then
      s := s + Format(_('  (+%d thông báo khác)'), [Length(FPlan.Msgs) - 1]);
    LblInfo.Font.Color := HexToColor('#B91C1C');
    LblInfo.Hint := string.Join(LineEnding, FPlan.Msgs);
    LblInfo.ShowHint := True;
  end
  else
  begin
    s := Format(_('Sẽ tạo %s thư mục mới · %s đã có (bỏ qua)'), [FmtInt(FPlan.NewCount), FmtInt(FPlan.ExistCount)]);
    if FPlan.ErrCount > 0 then
      s := s + Format(_(' · %s lỗi (không tạo)'), [FmtInt(FPlan.ErrCount)]);
    if FPlan.DupCount > 0 then
      s := s + Format(_(' · %d trùng tên đã gộp'), [FPlan.DupCount]);
    if FPlan.Rows > 0 then
      s := s + Format(_(' · danh sách %d dòng'), [FPlan.Rows]);
    LblInfo.Font.Color := ClrText;
    LblInfo.ShowHint := False;
  end;
  LblInfo.Caption := s;
  if FPlan.Columns <> '' then
    LblVars.Caption := _('Biến từ danh sách: ') + FPlan.Columns + LineEnding +
      _('Có sẵn: {yyyy} {mm} {dd} {quy} {stt} · [lặp: t = 1..12] · [nếu: cột = giá trị] · [sắp: cột]')
  else
    LblVars.Caption := _('Có sẵn: {yyyy} {mm} {dd} {quy} {stt} · [lặp: t = 1..12] · [nếu: cột = giá trị] · [sắp: cột]');
  BtnCreate.Enabled := FPlan.NewCount > 0;
end;

procedure TMkPanel.TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  TextType: TVSTTextType; var CellText: String);
var
  i: Integer;
begin
  CellText := '';
  i := Node^.Index;
  if i > High(FPlan.Items) then
    Exit;
  with FPlan.Items[i] do
    case Column of
      0: CellText := StringOfChar(' ', (Level - 1) * 5) + Name;
      1: CellText := MkStatusText(Status);
      2: CellText := Note;
    end;
end;

procedure TMkPanel.TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; TextType: TVSTTextType);
var
  i: Integer;
begin
  i := Node^.Index;
  if i > High(FPlan.Items) then
    Exit;
  case FPlan.Items[i].Status of
    MK_NEW, MK_DONE:
      if Column <> 2 then
        TargetCanvas.Font.Color := HexToColor('#15803D');
    MK_EXISTS:
      TargetCanvas.Font.Color := ClrMuted;
  else
    TargetCanvas.Font.Color := HexToColor('#B91C1C');
  end;
  if (Column = 0) and (FPlan.Items[i].Level = 1) then
    TargetCanvas.Font.Style := [fsBold];
end;

procedure TMkPanel.TreeGetImage(Sender: TBaseVirtualTree; Node: PVirtualNode; Kind: TVTImageKind;
  Column: TColumnIndex; var Ghosted: Boolean; var ImageIndex: Integer);
var
  i: Integer;
begin
  if (Column <> 0) or not (Kind in [ikNormal, ikSelected]) then
    Exit;
  i := Node^.Index;
  if i > High(FPlan.Items) then
    Exit;
  case FPlan.Items[i].Status of
    MK_NEW, MK_DONE: ImageIndex := IMG_NEW;
    MK_EXISTS: ImageIndex := IMG_EXISTS;
  else
    ImageIndex := IMG_ERR;
  end;
end;

procedure TMkPanel.TreeDblClick(Sender: TObject);
var
  n: PVirtualNode;
begin
  n := Tree.FocusedNode;
  if (n = nil) or (Integer(n^.Index) > High(FPlan.Items)) then
    Exit;
  if DirectoryExists(LongPath(FPlan.Items[n^.Index].Path)) then
    ShellOpen(FPlan.Items[n^.Index].Path);
end;

procedure TMkPanel.TplSelect(Sender: TObject);
var
  t, d: string;
  o: TMkOptions;
begin
  if CbTpl.ItemIndex < 0 then
    Exit;
  o := DefaultMkOptions;
  if not MkLoadTemplate(CbTpl.Items[CbTpl.ItemIndex], t, d, o) then
    Exit;
  FLoading := True;
  try
    FCurName := CbTpl.Items[CbTpl.ItemIndex];
    MemoTpl.Text := t;
    MemoData.Text := d;
    ApplyOptions(o);
  finally
    FLoading := False;
  end;
  SaveCurrent;
  Preview;
end;

procedure TMkPanel.SaveClick(Sender: TObject);
begin
  if FCurName = '' then
  begin
    SaveAsClick(Sender);
    Exit;
  end;
  if MkSaveTemplate(FCurName, MemoTpl.Text, MemoData.Text, Options) then
    LblInfo.Caption := Format(_('Đã lưu mẫu "%s"'), [FCurName]);
end;

procedure TMkPanel.SaveAsClick(Sender: TObject);
var
  n: string;
begin
  n := FCurName;
  if not InputQuery(_('Lưu mẫu'), _('Tên mẫu:'), n) then
    Exit;
  n := Trim(n);
  if (n = '') or (n[1] = '_') then
    Exit;
  if MkSaveTemplate(n, MemoTpl.Text, MemoData.Text, Options) then
  begin
    FCurName := n;
    FillTemplates(n);
    SaveCurrent;
  end;
end;

procedure TMkPanel.DelClick(Sender: TObject);
begin
  if CbTpl.ItemIndex < 0 then
    Exit;
  if MessageDlg(_('Xoá mẫu'), Format(_('Xoá mẫu "%s"? (chỉ xoá mẫu, không động tới thư mục nào)'),
    [CbTpl.Items[CbTpl.ItemIndex]]), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  MkDeleteTemplate(CbTpl.Items[CbTpl.ItemIndex]);
  FCurName := '';
  FillTemplates('');
  SaveCurrent;
end;

procedure TMkPanel.BrowseClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục gốc để tạo thư mục');
    if DirectoryExists(EdRoot.Text) then
      d.InitialDir := EdRoot.Text;
    if d.Execute then
      EdRoot.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TMkPanel.ScanRootClick(Sender: TObject);
begin
  if Assigned(FGetRoot) then
    EdRoot.Text := FGetRoot();
end;

procedure TMkPanel.PreviewClick(Sender: TObject);
begin
  Timer.Enabled := False;
  SaveCurrent;
  Preview;
end;

procedure TMkPanel.CreateClick(Sender: TObject);
var
  msg, typed, log: string;
  n: Integer;
begin
  Timer.Enabled := False;
  SaveCurrent;
  Preview;   // lập lại ngay trước khi tạo (ổ có thể vừa thay đổi)
  if FPlan.NewCount = 0 then
  begin
    MessageDlg(_('Tạo thư mục'), _('Không có thư mục mới nào để tạo.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  msg := Format(_('Tạo %s thư mục mới trong:'), [FmtInt(FPlan.NewCount)]) + LineEnding + FPlan.Root + LineEnding +
    LineEnding + _('Thư mục đã có được giữ nguyên; không xoá, không đổi tên, không động tới file.') + LineEnding +
    _('Thư mục mới kế thừa phân quyền của thư mục cha.');
  if FPlan.ErrCount > 0 then
    msg := msg + LineEnding + Format(_('%d thư mục lỗi sẽ bị bỏ qua.'), [FPlan.ErrCount]);
  if IsNetworkPath(FPlan.Root) then
    msg := msg + LineEnding + LineEnding + _('Đây là thư mục mạng – mọi người có quyền ở thư mục cha sẽ thấy ngay các thư mục mới.');
  if FPlan.NewCount > 500 then
  begin
    typed := '';
    if not InputQuery(_('Tạo thư mục'), msg + LineEnding + LineEnding +
      Format(_('Số lượng lớn – gõ %d để xác nhận:'), [FPlan.NewCount]), typed) then
      Exit;
    if Trim(typed) <> IntToStr(FPlan.NewCount) then
    begin
      MessageDlg(_('Tạo thư mục'), _('Số không khớp – chưa tạo gì.'), mtWarning, [mbOK], 0);
      Exit;
    end;
  end
  else if MessageDlg(_('Tạo thư mục'), msg, mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  Screen.Cursor := crHourGlass;
  try
    n := MkExecute(FPlan, log);
  finally
    Screen.Cursor := crDefault;
  end;
  Tree.Invalidate;
  msg := Format(_('Đã tạo %s thư mục.'), [FmtInt(n)]);
  if n < FPlan.NewCount then
    msg := msg + LineEnding + Format(_('%d thư mục không tạo được – xem cột Ghi chú.'), [FPlan.NewCount - n]);
  if log <> '' then
    msg := msg + LineEnding + LineEnding + _('Nhật ký: ') + log + LineEnding +
      _('Hoàn tác được (xoá các thư mục vừa tạo nếu vẫn rỗng): Hoàn tác & nhật ký › Hoàn tác lần tạo gần nhất.');
  LblInfo.Caption := Format(_('Đã tạo %s thư mục'), [FmtInt(n)]);
  MessageDlg(_('Tạo thư mục'), msg, mtInformation, [mbOK], 0);
  Preview;
end;

procedure TMkPanel.MoreClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnMore.ClientToScreen(Point(0, BtnMore.Height));
  PopMore.PopUp(p.X, p.Y);
end;

procedure TMkPanel.UndoClick(Sender: TObject);
var
  log: string;
  when: TDateTime;
  created, removed, kept: Integer;
  msg: string;
begin
  log := MkLastLog(when, created);
  if log = '' then
  begin
    MessageDlg(_('Hoàn tác'), _('Không có lần tạo thư mục nào để hoàn tác.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(_('Hoàn tác'), Format(_('Lần tạo lúc %s: %d thư mục.'), [FmtDate(when), created]) + LineEnding +
    LineEnding + _('Xoá các thư mục do lần đó tạo ra – CHỈ những thư mục vẫn còn rỗng (đã có file / thư mục con khác thì giữ nguyên).') +
    LineEnding + LineEnding + _('Hoàn tác?'), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  Screen.Cursor := crHourGlass;
  try
    removed := MkUndo(log, kept);
  finally
    Screen.Cursor := crDefault;
  end;
  msg := Format(_('Đã xoá %d thư mục rỗng.'), [removed]);
  if kept > 0 then
    msg := msg + LineEnding + Format(_('Giữ lại %d thư mục vì đã có nội dung.'), [kept]);
  MessageDlg(_('Hoàn tác'), msg, mtInformation, [mbOK], 0);
  Preview;
end;

procedure TMkPanel.LogDirClick(Sender: TObject);
begin
  ForceDirectories(MkLogDir);
  ShellOpen(MkLogDir);
end;

procedure TMkPanel.TplDirClick(Sender: TObject);
begin
  ForceDirectories(MkTemplateDir);
  ShellOpen(MkTemplateDir);
end;

procedure TMkPanel.HelpClick(Sender: TObject);
var
  f: TForm;
  m: TMemo;
begin
  f := TForm.CreateNew(Self);
  try
    f.Caption := _('Cú pháp mẫu – Tạo thư mục');
    f.Position := poOwnerFormCenter;
    f.Width := S(860);
    f.Height := S(560);
    f.Color := clWhite;
    m := TMemo.Create(f);
    m.Parent := f;
    m.Align := alClient;
    m.BorderSpacing.Around := S(8);
    m.ReadOnly := True;
    m.ScrollBars := ssAutoBoth;
    m.WordWrap := False;
    m.Font.Name := MonoFontName;
    m.Font.Size := FS(10);
    m.Text := MkSyntaxHelp;
    f.ShowModal;
  finally
    f.Free;
  end;
end;

procedure TMkPanel.CsvClick(Sender: TObject);
var
  d: TOpenDialog;
begin
  d := TOpenDialog.Create(Self);
  try
    d.Title := _('Mở danh sách');
    d.Filter := _('Danh sách (*.csv;*.txt;*.tsv)|*.csv;*.txt;*.tsv|Mọi file|*.*');
    if d.Execute then
      MemoData.Text := MkReadDataFile(d.FileName);
  finally
    d.Free;
  end;
end;

procedure TMkPanel.UnitsClick(Sender: TObject);
var
  u: TUnitRowArray;
  L: TStringList;
  i: Integer;
  nm, grp: string;
  hasGrp: Boolean;
begin
  if not Assigned(FGetUnits) then
    Exit;
  u := FGetUnits();
  hasGrp := False;
  for i := 0 to High(u) do
    if (not u[i].IsRest) and (u[i].Group <> '') then
      hasGrp := True;
  L := TStringList.Create;
  try
    if hasGrp then
      L.Add(_('Tên;Nhóm;Đường dẫn'))
    else
      L.Add(_('Tên;Đường dẫn'));
    for i := 0 to High(u) do
    begin
      if u[i].IsRest then
        Continue;
      nm := u[i].Title;
      if nm = '' then
        nm := ExtractFileName(ExcludeTrailingPathDelimiter(u[i].Name));
      grp := u[i].Group;
      if hasGrp then
        L.Add(nm + ';' + grp + ';' + u[i].Name)
      else
        L.Add(nm + ';' + u[i].Name);
    end;
    if L.Count <= 1 then
    begin
      MessageDlg(_('Danh sách'), _('Chưa có nhóm dữ liệu – khai báo ở thẻ Nhóm dữ liệu hoặc dán danh sách vào ô.'),
        mtInformation, [mbOK], 0);
      Exit;
    end;
    ChkHeader.Checked := True;
    MemoData.Text := TrimRight(L.Text);
  finally
    L.Free;
  end;
end;

end.
