{ tFolderAudit – chụp / khôi phục trạng thái giao diện khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ áp dụng ngay).

  Cách làm chung tKit (mẫu tNetKit tnk_uistate): duyệt cây component theo chủ sở hữu (Owner), đặt cho mỗi component một
  "đường dẫn" = chuỗi <lớp>#<thứ tự trong các anh em cùng lớp> từ form xuống, VD 'TPanel#3/TTfaSubNav#0'. Giao diện dựng
  bằng mã theo cùng trình tự nên bản mới có cùng đường dẫn; component tạo muộn (trang dựng khi mở lần đầu) chỉ nối vào
  cuối danh sách anh em nên không làm lệch đường dẫn của cái khác.
  Chỉ giữ thứ người dùng chọn / gõ – không đụng chữ đã dịch:
    - TPageControl: trang đang mở · TTfaSubNav: trang con đang mở
    - TComboBox: mục đang chọn (cùng số mục), chữ gõ tay nếu là ô nhập được (csDropDown)
    - TSpinEdit: giá trị · TEdit: chữ · TListBox (chọn một): dòng đang chọn (cùng số dòng)
    - TCheckBox: trạng thái (chỉ đặt lại khi khác bản mới dựng – thường cùng giá trị vì dựng từ cài đặt)
  Ô chữ nhiều dòng (TMemo – thường là chữ kết quả đã dịch), bảng… do panel tự giữ (tfa_services). }
unit tfa_uistate;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, contnrs, Controls, StdCtrls, ComCtrls, Spin, tfa_subnav;

type
  TUiSnap = class
  private
    FKeys: TFPStringHashTable;   // đường dẫn → giá trị
    FCount, FRestored: Integer;
    procedure Walk(Root: TComponent; const Prefix: string; Restore: Boolean);
    procedure Put(const Path, V: string);
    function Get(const Path: string; out V: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Capture(Root: TComponent);
    { trả về số component đã khôi phục }
    function Restore(Root: TComponent): Integer;
    function Count: Integer;
  end;

implementation

constructor TUiSnap.Create;
begin
  FKeys := TFPStringHashTable.Create;
end;

destructor TUiSnap.Destroy;
begin
  FKeys.Free;
  inherited Destroy;
end;

function TUiSnap.Count: Integer;
begin
  Result := FCount;
end;

procedure TUiSnap.Put(const Path, V: string);
begin
  FKeys.Add(Path, #1 + V);   // #1: phân biệt chữ rỗng với "không có"
  Inc(FCount);
end;

function TUiSnap.Get(const Path: string; out V: string): Boolean;
begin
  V := FKeys.Items[Path];
  Result := V <> '';
  if Result then
    Delete(V, 1, 1);
end;

procedure TUiSnap.Walk(Root: TComponent; const Prefix: string; Restore: Boolean);
var
  i, k, n: Integer;
  c: TComponent;
  cnt: TStringList;
  path, v, cls: string;
  nav: TTfaSubNav;
  cb: TComboBox;
  lb: TListBox;
  p: SizeInt;
begin
  cnt := TStringList.Create;
  try
    cnt.Sorted := True;
    for i := 0 to Root.ComponentCount - 1 do
    begin
      c := Root.Components[i];
      cls := c.ClassName;
      k := cnt.IndexOf(cls);
      if k < 0 then
        k := cnt.AddObject(cls, TObject(PtrInt(0)));
      n := PtrInt(cnt.Objects[k]);
      cnt.Objects[k] := TObject(PtrInt(n + 1));
      path := Prefix + '/' + cls + '#' + IntToStr(n);
      if c is TTfaSubNav then
      begin
        nav := TTfaSubNav(c);
        if Restore then
        begin
          if Get(path, v) then
          begin
            p := StrToIntDef(v, -1);
            if (p >= 0) and (p < nav.Count) and (nav.ActivePage <> nav.PageAt(p)) then
            begin
              nav.ActivePage := nav.PageAt(p);
              Inc(FRestored);
            end;
          end;
        end
        else
          for k := 0 to nav.Count - 1 do
            if nav.PageAt(k) = nav.ActivePage then
              Put(path, IntToStr(k));
      end
      else if c is TPageControl then
      begin
        if Restore then
        begin
          if Get(path, v) and (StrToIntDef(v, -1) >= 0) and (StrToIntDef(v, -1) < TPageControl(c).PageCount) and
            (TPageControl(c).ActivePageIndex <> StrToIntDef(v, 0)) then
          begin
            TPageControl(c).ActivePageIndex := StrToIntDef(v, 0);
            Inc(FRestored);
          end;
        end
        else
          Put(path, IntToStr(TPageControl(c).ActivePageIndex));
      end
      else if c is TComboBox then
      begin
        cb := TComboBox(c);
        if Restore then
        begin
          if Get(path, v) then
          begin
            p := Pos('|', v);   // số mục|chỉ số|chữ
            if (p > 0) and (StrToIntDef(Copy(v, 1, p - 1), -1) = cb.Items.Count) then
            begin
              Delete(v, 1, p);
              p := Pos('|', v);
              if p > 0 then
              begin
                k := StrToIntDef(Copy(v, 1, p - 1), -2);
                Delete(v, 1, p);
                if (k >= -1) and (k < cb.Items.Count) and (cb.ItemIndex <> k) then
                  cb.ItemIndex := k;
                if (cb.Style = csDropDown) and (cb.Text <> v) then
                  cb.Text := v;
                Inc(FRestored);
              end;
            end;
          end;
        end
        else
          Put(path, IntToStr(cb.Items.Count) + '|' + IntToStr(cb.ItemIndex) + '|' + cb.Text);
      end
      else if c is TCustomSpinEdit then
      begin
        if Restore then
        begin
          if Get(path, v) and (StrToIntDef(v, TCustomSpinEdit(c).Value) <> TCustomSpinEdit(c).Value) then
          begin
            TCustomSpinEdit(c).Value := StrToIntDef(v, TCustomSpinEdit(c).Value);
            Inc(FRestored);
          end;
        end
        else
          Put(path, IntToStr(TCustomSpinEdit(c).Value));
      end
      else if c is TEdit then
      begin
        if Restore then
        begin
          if Get(path, v) and (TEdit(c).Text <> v) then
          begin
            TEdit(c).Text := v;
            Inc(FRestored);
          end;
        end
        else
          Put(path, TEdit(c).Text);
      end
      else if (c is TCheckBox) and (TCheckBox(c).State <> cbGrayed) then
      begin
        // ô đánh dấu: chỉ khôi phục khi khác (thường cùng giá trị vì dựng từ cài đặt) – sự kiện đổi chạy như người dùng bấm
        if Restore then
        begin
          if Get(path, v) and ((v = '1') <> TCheckBox(c).Checked) and TCheckBox(c).Enabled then
          begin
            TCheckBox(c).Checked := v = '1';
            Inc(FRestored);
          end;
        end
        else
          Put(path, IfThen(TCheckBox(c).Checked, '1', '0'));
      end
      else if (c is TListBox) and not TListBox(c).MultiSelect then
      begin
        lb := TListBox(c);
        if Restore then
        begin
          if Get(path, v) then
          begin
            p := Pos('|', v);   // số dòng|chỉ số
            if (p > 0) and (StrToIntDef(Copy(v, 1, p - 1), -1) = lb.Items.Count) then
            begin
              k := StrToIntDef(Copy(v, p + 1, MaxInt), -2);
              if (k >= -1) and (k < lb.Items.Count) and (lb.ItemIndex <> k) then
              begin
                lb.ItemIndex := k;
                Inc(FRestored);
              end;
            end;
          end;
        end
        else
          Put(path, IntToStr(lb.Items.Count) + '|' + IntToStr(lb.ItemIndex));
      end;
      if c.ComponentCount > 0 then
        Walk(c, path, Restore);
    end;
  finally
    cnt.Free;
  end;
end;

procedure TUiSnap.Capture(Root: TComponent);
begin
  FKeys.Clear;
  FCount := 0;
  Walk(Root, '', False);
end;

function TUiSnap.Restore(Root: TComponent): Integer;
begin
  FRestored := 0;
  Walk(Root, '', True);
  Result := FRestored;
end;

end.
