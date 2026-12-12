{ tFolderAudit – TrungLap mở rộng: tìm theo TÊN (không đọc nội dung file – chỉ dùng tên, cỡ, ngày từ lần quét).
    DM_NAME    – trùng tên: cùng tên (không phân biệt hoa thường, dấu tiếng Việt) ở thư mục khác nhau
    DM_SIMILAR – tên gần giống: bỏ dấu / hoa thường / ký tự ngăn cách / đuôi kiểu bản sao ("Copy", "(1)", "final"…),
                 rồi so độ giống (khoảng cách Levenshtein) ≥ ngưỡng, chỉ trong cùng đuôi file
    DM_SERIES  – chuỗi bản sao lưu / phiên bản: tên = gốc + mốc thời gian (2026-12-01, 20261201, 01-12-2026, _2300…)
                 hoặc số phiên bản (_v2, (3), .001) + đuôi; giữ lại theo chính sách (N bản mới nhất · theo tuổi · GFS)
                 và kiểm tra sức khoẻ chuỗi (bản mới nhất quá cũ, thiếu lần, bản nhỏ bất thường).
  Nhóm theo tên KHÔNG chắc trùng nội dung: tfa_dupact chỉ cho Cách ly / Thùng rác và kiểm tra lại cỡ + ngày sửa trước khi xử lý.
  Không phụ thuộc LCL. }
unit tfa_dupname;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DateUtils, Math, contnrs, tfa_model, tfa_report, tfa_dup;

{ tên chuẩn hoá: chữ thường, bỏ dấu tiếng Việt, ký tự ngăn cách → 1 khoảng trắng }
function NormName(const S: string): string;
{ tên (không đuôi file) → tên chuẩn hoá đã bỏ dấu hiệu bản sao: "(2)", "- Copy", "Copy of", "_v3", "final"… }
function StripCopyMarks(const RawNoExt: string): string;
{ % giống nhau (0–100) của 2 chuỗi đã chuẩn hoá }
function NameSimilarity(const A, B: string): Integer;
{ tách tên (không đuôi) → gốc + mốc thời gian / số phiên bản. True nếu tìm thấy mốc }
function SplitStamp(const NameNoExt: string; out Base: string; out Stamp: TDateTime; out Ver: Int64): Boolean;

{ tìm nhóm theo tên trong danh sách ứng viên (đã lọc cỡ, loại). Kết quả ghi vào R.Groups }
procedure DupFindByName(var Cands: TDupFileArray; R: TDupResult; Cancel: PBoolean);
{ chính sách giữ lại cho chuỗi sao lưu – đặt Keep cho từng file }
procedure ApplySeriesPolicy(R: TDupResult; const P: TSeriesPolicy; NowT: TDateTime);
{ cảnh báo sức khoẻ một chuỗi sao lưu ('' = ổn) }
function SeriesHealth(const G: TDupGroup; NowT: TDateTime): string;
{ chính sách → chữ ngắn (báo cáo, dòng lệnh) }
function SeriesPolicyText(const P: TSeriesPolicy): string;
{ "7d,4w,12m,2y" / "keep:7" / "age:90,3" → chính sách. False nếu sai cú pháp }
function ParseSeriesPolicy(const S: string; var P: TSeriesPolicy): Boolean;
{ "Không phải trùng": nhóm người dùng đã bỏ qua – khoá "<kiểu>|<tên chung>", lưu dup-ignore.txt cạnh cài đặt }
function DupIgnoreKey(const G: TDupGroup): string;
procedure DupIgnoreAdd(const Key: string);
{ bỏ các nhóm đã đánh dấu "Không phải trùng" – trả số nhóm bị bỏ }
function DupApplyIgnore(R: TDupResult): Integer;
{ chạy theo kiểu tìm trong Opt.Mode (nội dung hoặc theo tên) }
function DupRunAny(Root: TDirNode; const Opt: TDupOptions; const UnitRows: TUnitRowArray; Progress: TDupProgress): TDupResult;

implementation

uses
  RegExpr, tfa_i18n, tfa_fmt, tfa_profiles;

{ UTF-8 → mã điểm (tự giải mã – không cần bộ chuyển mã Unicode của hệ thống, bản dòng lệnh Linux không có) }
function NextCp(const S: string; var I: Integer): Cardinal;
var
  b: Byte;
  n, k: Integer;
begin
  b := Ord(S[I]);
  Inc(I);
  if b < $80 then Exit(b);
  if b >= $F0 then begin Result := b and $07; n := 3; end
  else if b >= $E0 then begin Result := b and $0F; n := 2; end
  else if b >= $C0 then begin Result := b and $1F; n := 1; end
  else Exit($FFFD);
  for k := 1 to n do
  begin
    if (I > Length(S)) or ((Ord(S[I]) and $C0) <> $80) then
      Exit($FFFD);
    Result := (Result shl 6) or (Ord(S[I]) and $3F);
    Inc(I);
  end;
end;

function CpToUtf8(C: Cardinal): string;
begin
  if C < $80 then Result := Chr(C)
  else if C < $800 then Result := Chr($C0 or (C shr 6)) + Chr($80 or (C and $3F))
  else if C < $10000 then Result := Chr($E0 or (C shr 12)) + Chr($80 or ((C shr 6) and $3F)) + Chr($80 or (C and $3F))
  else Result := Chr($F0 or (C shr 18)) + Chr($80 or ((C shr 12) and $3F)) + Chr($80 or ((C shr 6) and $3F)) + Chr($80 or (C and $3F));
end;

var
  VnMap: array of record Cp: Cardinal; Base: Char; end;

procedure InitVnMap;
const
  LOW8 = 'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';  {noi18n}
  UP8 = 'ÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴÈÉẸẺẼÊỀẾỆỂỄÌÍỊỈĨÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠÙÚỤỦŨƯỪỨỰỬỮỲÝỴỶỸĐ';  {noi18n}
  BASE = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';
var
  i, k, n: Integer;
  src: string;
  pass: Integer;
begin
  SetLength(VnMap, 2 * Length(BASE));
  n := 0;
  for pass := 0 to 1 do
  begin
    if pass = 0 then src := LOW8 else src := UP8;
    i := 1;
    k := 1;
    while (i <= Length(src)) and (k <= Length(BASE)) do
    begin
      VnMap[n].Cp := NextCp(src, i);
      VnMap[n].Base := BASE[k];
      Inc(n);
      Inc(k);
    end;
  end;
  SetLength(VnMap, n);
end;

function NormName(const S: string): string;
var
  i, k: Integer;
  c: Cardinal;
  ch: Char;
  prevSp, found: Boolean;
begin
  Result := '';
  prevSp := True;
  i := 1;
  while i <= Length(S) do
  begin
    c := NextCp(S, i);
    if (c >= $0300) and (c <= $036F) then
      Continue;   // dấu tổ hợp (NFD – tên file trên macOS)
    if (c >= Ord('A')) and (c <= Ord('Z')) then
      c := c + 32;
    if c >= $80 then
    begin
      found := False;
      for k := 0 to High(VnMap) do
        if VnMap[k].Cp = c then
        begin
          c := Ord(VnMap[k].Base);
          found := True;
          Break;
        end;
      if not found then
      begin
        // chữ khác (Hán, Thái, …) giữ nguyên
        Result := Result + CpToUtf8(c);
        prevSp := False;
        Continue;
      end;
    end;
    ch := Chr(c);
    if ch in ['a'..'z', '0'..'9'] then
    begin
      Result := Result + ch;
      prevSp := False;
    end
    else if not prevSp then
    begin
      Result := Result + ' ';
      prevSp := True;
    end;
  end;
  Result := Trim(Result);
end;

function StripCopyMarks(const RawNoExt: string): string;
const
  // dấu hiệu bản sao / bản sửa (đã chuẩn hoá: chữ thường, không dấu) – chỉ bỏ ở ĐẦU hoặc CUỐI tên
  MARKS: array[0..16] of string = ('copy of', 'conflicted copy', 'copy', 'ban sao', 'sao chep', 'final', 'new', 'moi', 'old', 'cu',
    'backup', 'bak', 'edited', 'sua', 'draft', 'nhap', 'latest');
var
  s, w: string;
  changed: Boolean;
  i: Integer;
  re: TRegExpr;
begin
  re := TRegExpr.Create;
  try
    // "(2)" ở cuối tên gốc (Windows / trình duyệt tự đặt khi trùng) – số trong ngoặc mới bỏ, "Quý 3" thì giữ
    s := RawNoExt;
    re.Expression := '\s*[\(\[]\d{1,3}[\)\]]\s*$';
    while re.Exec(s) do
      s := Copy(s, 1, re.MatchPos[0] - 1);
    s := ' ' + NormName(s) + ' ';
    repeat
      changed := False;
      // v2 · ver 3 · rev 4 ở cuối
      re.Expression := '\s(v\d{1,3}|ver\s?\d{1,3}|rev\s?\d{1,3})\s*$';
      if re.Exec(s) then
      begin
        s := Copy(s, 1, re.MatchPos[0]);
        changed := True;
      end;
      for i := 0 to High(MARKS) do
      begin
        // "… copy", "… copy 2", "… ban sao 3"
        re.Expression := '\s' + MARKS[i] + '(\s\d{1,3})?\s*$';
        if (Length(s) > Length(MARKS[i]) + 3) and re.Exec(s) then
        begin
          s := Copy(s, 1, re.MatchPos[0]);
          changed := True;
        end;
        w := ' ' + MARKS[i] + ' ';
        if (Pos(w, s) = 1) and (Length(s) > Length(w) + 1) then
        begin
          s := Copy(s, Length(w), MaxInt);   // "copy of …", "ban sao …"
          changed := True;
        end;
      end;
    until not changed;
  finally
    re.Free;
  end;
  Result := Trim(s);
  if Result = '' then
    Result := NormName(RawNoExt);
end;

function NameSimilarity(const A, B: string): Integer;
var
  ua, ub: array of Cardinal;
  n, m, i, j, cost: Integer;
  prev, cur: array of Integer;

  procedure Cps(const S: string; var O: array of Cardinal; out N: Integer);
  var
    i: Integer;
  begin
    N := 0;
    i := 1;
    while i <= Length(S) do
    begin
      O[N] := NextCp(S, i);
      Inc(N);
    end;
  end;

begin
  if A = B then
    Exit(100);
  SetLength(ua, Length(A));
  SetLength(ub, Length(B));
  Cps(A, ua, n);
  Cps(B, ub, m);
  if (n = 0) or (m = 0) then
    Exit(0);
  // chênh lệch độ dài quá lớn → không cần tính
  if Abs(n - m) * 100 div Max(n, m) > 50 then
    Exit(100 - Abs(n - m) * 100 div Max(n, m));
  SetLength(prev, m + 1);
  SetLength(cur, m + 1);
  for j := 0 to m do
    prev[j] := j;
  for i := 1 to n do
  begin
    cur[0] := i;
    for j := 1 to m do
    begin
      if ua[i - 1] = ub[j - 1] then cost := 0 else cost := 1;
      cur[j] := Min(Min(prev[j] + 1, cur[j - 1] + 1), prev[j - 1] + cost);
    end;
    prev := Copy(cur);
  end;
  Result := 100 - Round(prev[m] * 100 / Max(n, m));
end;

function ValidDate(Y, M, D, H, N, S: Integer; out T: TDateTime): Boolean;
begin
  Result := (Y >= 1990) and (Y <= 2099) and IsValidDateTime(Y, M, D, Min(H, 23), Min(N, 59), Min(S, 59), 0) and (H < 24) and (N < 60) and (S < 60);
  if Result then
    T := EncodeDateTime(Y, M, D, H, N, S, 0);
end;

function SplitStamp(const NameNoExt: string; out Base: string; out Stamp: TDateTime; out Ver: Int64): Boolean;
var
  re: TRegExpr;
  pos0, len0, y, mo, d, h, mi, se: Integer;
  t: TDateTime;
  s: string;

  function G(i: Integer): Integer;
  begin
    if (i <= re.SubExprMatchCount) and (re.Match[i] <> '') then
      Result := StrToIntDef(re.Match[i], 0)
    else
      Result := 0;
  end;

begin
  Result := False;
  Base := NameNoExt;
  Stamp := 0;
  Ver := -1;
  pos0 := 0;
  len0 := 0;
  re := TRegExpr.Create;
  try
    // 1. yyyy-mm-dd [hh mm [ss]] (kể cả viết liền 20261201_2300) – lấy mốc CUỐI CÙNG trong tên
    re.Expression := '(?:^|\D)(((?:19|20)\d\d)[-_.]?(\d\d)[-_.]?(\d\d)(?:[-_ T.]?(\d\d)[-_:.h]?(\d\d)(?:[-_:.m]?(\d\d))?)?)(?:\D|$)';
    if re.Exec(NameNoExt) then
      repeat
        y := G(2); mo := G(3); d := G(4); h := G(5); mi := G(6); se := G(7);
        if ValidDate(y, mo, d, h, mi, se, t) then
        begin
          Stamp := t;
          pos0 := re.MatchPos[1];
          len0 := re.MatchLen[1];
          Result := True;
        end;
      until not re.ExecNext;
    // 2. dd-mm-yyyy / dd.mm.yyyy / ddmmyyyy [hh mm]
    if not Result then
    begin
      re.Expression := '(?:^|\D)((\d\d)[-_.]?(\d\d)[-_.]?((?:19|20)\d\d)(?:[-_ T.]?(\d\d)[-_:.h]?(\d\d))?)(?:\D|$)';
      if re.Exec(NameNoExt) then
        repeat
          if ValidDate(G(4), G(3), G(2), G(5), G(6), 0, t) then
          begin
            Stamp := t;
            pos0 := re.MatchPos[1];
            len0 := re.MatchLen[1];
            Result := True;
          end;
        until not re.ExecNext;
    end;
    // 3. số phiên bản ở cuối: _v12 · (3) · -003 · .001 · " 2"
    if not Result then
    begin
      re.Expression := '(?:[-_. ]v|[-_. ]ver|[-_. ]rev|\(|[-_. ])(\d{1,6})\)?\s*$';
      re.ModifierI := True;
      if re.Exec(NameNoExt) then
      begin
        Ver := StrToInt64Def(re.Match[1], -1);
        if Ver >= 0 then
        begin
          pos0 := re.MatchPos[0];
          len0 := re.MatchLen[0];
          Result := True;
        end;
      end;
    end;
    if Result then
    begin
      s := Copy(NameNoExt, 1, pos0 - 1) + ' ' + Copy(NameNoExt, pos0 + len0, MaxInt);
      Base := NormName(s);
      if Base = '' then
        Base := '#';   // tên chỉ có ngày (VD 2026-12-01.bak)
    end;
  finally
    re.Free;
  end;
end;

{ ---------- gom nhóm ---------- }

function ExtOf(const Path: string): string;
begin
  Result := LowerCase(ExtractFileExt(Path));
  if (Result <> '') and (Result[1] = '.') then
    Delete(Result, 1, 1);
end;

{ đuôi sao lưu (.bak .old .001 …) → coi là một phần tên, đuôi thật là đuôi trước đó (db.sql.bak → gốc "db", đuôi "sql") }
procedure SplitNameExt(const FileName: string; out NameNoExt, Ext: string; out BackupExtVer: Int64);
var
  e: string;
begin
  BackupExtVer := -1;
  NameNoExt := ChangeFileExt(FileName, '');
  e := ExtOf(FileName);
  if (e = 'bak') or (e = 'old') or (e = 'backup') or (e = 'orig') or (e = 'prev') or
     ((Length(e) = 3) and (e[1] in ['0'..'9']) and (e[2] in ['0'..'9']) and (e[3] in ['0'..'9'])) then
  begin
    if e[1] in ['0'..'9'] then
      BackupExtVer := StrToInt64Def(e, -1);
    Ext := ExtOf(NameNoExt);
    if Ext <> '' then
      NameNoExt := ChangeFileExt(NameNoExt, '');
    if Ext = '' then
      Ext := e
    else
      Ext := Ext + '.' + e;
    if BackupExtVer >= 0 then
      Ext := ExtOf(NameNoExt + '.x') + '.###';   // .001 .002 → cùng chuỗi
  end
  else
    Ext := e;
end;

type
  TKeyed = record
    Key: string;
    Idx: Integer;
  end;
  TKeyedArray = array of TKeyed;

procedure SortKeyed(var A: TKeyedArray);
  procedure QS(L, R: Integer);
  var
    i, j: Integer;
    p: string;
    t: TKeyed;
  begin
    repeat
      i := L; j := R;
      p := A[(L + R) shr 1].Key;
      repeat
        while A[i].Key < p do Inc(i);
        while A[j].Key > p do Dec(j);
        if i <= j then
        begin
          t := A[i]; A[i] := A[j]; A[j] := t;
          Inc(i); Dec(j);
        end;
      until i > j;
      if L < j then QS(L, j);
      L := i;
    until i >= R;
  end;
begin
  if Length(A) > 1 then
    QS(0, High(A));
end;

procedure AddGroup(R: TDupResult; const Cands: TDupFileArray; const Members: array of Integer; Kind: Integer;
  const Key: string; Score: Integer);
var
  g, i: Integer;
  same: Boolean;
begin
  g := Length(R.Groups);
  SetLength(R.Groups, g + 1);
  R.Groups[g] := Default(TDupGroup);
  R.Groups[g].Kind := Kind;
  R.Groups[g].Key := Key;
  R.Groups[g].Score := Score;
  SetLength(R.Groups[g].Files, Length(Members));
  same := True;
  for i := 0 to High(Members) do
  begin
    R.Groups[g].Files[i] := Cands[Members[i]];
    if Cands[Members[i]].Size <> Cands[Members[0]].Size then
      same := False;
  end;
  R.Groups[g].SameSize := same;
  R.Groups[g].Size := Cands[Members[0]].Size;
  R.Groups[g].Cat := DupCatTitle(DupCatKeyOf(ExtOf(Cands[Members[0]].Path)));
end;

{ union-find cho tên gần giống }
function Find(var P: array of Integer; X: Integer): Integer;
begin
  while P[X] <> X do
  begin
    P[X] := P[P[X]];
    X := P[X];
  end;
  Result := X;
end;

procedure DupFindByName(var Cands: TDupFileArray; R: TDupResult; Cancel: PBoolean);
const
  BUCKET_MAX = 1500;   // nhóm thô lớn hơn thì chỉ so khoá đã bỏ đuôi bản sao (tránh n²)
var
  ks: TKeyedArray;
  i, j, k, a, b, n, minSim, sc, score: Integer;
  members: array of Integer;
  name, nx, ext, base, key, nb, na: string;
  stamp: TDateTime;
  ver, bver: Int64;
  par, scoreOf: array of Integer;
  norm, coarse: array of string;
  stampKey: array of string;   // DM_SIMILAR: mốc thời gian / phiên bản trong tên – khác mốc là chuỗi sao lưu, không phải tên gần giống
  dirs: TStringList;
  t0: QWord;
begin
  t0 := GetTickCount64;
  R.Groups := nil;
  n := Length(Cands);
  SetLength(ks, n);
  SetLength(norm, n);
  SetLength(coarse, n);
  SetLength(stampKey, n);
  for i := 0 to n - 1 do
  begin
    name := ExtractFileName(Cands[i].Path);
    Cands[i].Stamp := Cands[i].MTime;
    Cands[i].StampFromName := False;
    case R.Opt.Mode of
      DM_NAME:
        key := NormName(ChangeFileExt(name, '')) + '|' + ExtOf(name);
      DM_SIMILAR:
        begin
          norm[i] := StripCopyMarks(ChangeFileExt(name, ''));
          if SplitStamp(ChangeFileExt(name, ''), base, stamp, ver) then
            stampKey[i] := FloatToStr(stamp) + '/' + IntToStr(ver)
          else
            stampKey[i] := '';
          key := ExtOf(name) + '|' + norm[i];
        end;
      DM_SERIES:
        begin
          SplitNameExt(name, nx, ext, bver);
          if SplitStamp(nx, base, stamp, ver) then
          begin
            if stamp > 0 then
            begin
              Cands[i].Stamp := stamp;
              Cands[i].StampFromName := True;
            end;
            Cands[i].Ver := ver;
          end
          else if bver >= 0 then
          begin
            base := NormName(nx);
            Cands[i].Ver := bver;
          end
          else
            base := '';
          if base = '' then
            key := ''
          else
          begin
            key := base + '|' + ext;
            if not R.Opt.SeriesAcrossDirs then
              key := LowerCase(ExtractFileDir(Cands[i].Path)) + '|' + key;
          end;
        end;
    else
      key := '';
    end;
    ks[i].Key := key;
    ks[i].Idx := i;
  end;
  SortKeyed(ks);

  if R.Opt.Mode = DM_SIMILAR then
  begin
    // 1. union theo khoá đã bỏ dấu / đuôi bản sao
    SetLength(par, n);
    SetLength(scoreOf, n);
    for i := 0 to n - 1 do
    begin
      par[i] := i;
      scoreOf[i] := 100;
    end;
    i := 0;
    while i < n do
    begin
      j := i;
      while (j + 1 < n) and (ks[j + 1].Key = ks[i].Key) do
        Inc(j);
      for k := i + 1 to j do
        par[Find(par, ks[k].Idx)] := Find(par, ks[i].Idx);
      i := j + 1;
    end;
    // 2. độ giống ≥ ngưỡng trong cùng đuôi + 2 ký tự đầu (khoá thô)
    minSim := EnsureRange(R.Opt.MinSim, 50, 100);
    if minSim < 100 then
    begin
      for i := 0 to n - 1 do
      begin
        coarse[i] := ExtOf(Cands[i].Path) + '|' + Copy(norm[i], 1, 2);
        ks[i].Key := coarse[i] + '|' + Format('%.6d', [Length(norm[i])]) + '|' + norm[i];
        ks[i].Idx := i;
      end;
      SortKeyed(ks);
      i := 0;
      while i < n do
      begin
        if (Cancel <> nil) and Cancel^ then
          Break;
        j := i;
        while (j + 1 < n) and (coarse[ks[j + 1].Idx] = coarse[ks[i].Idx]) do
          Inc(j);
        if (j > i) and (j - i < BUCKET_MAX) then
          for a := i to j - 1 do
          begin
            na := norm[ks[a].Idx];
            if Length(na) < 4 then
              Continue;   // tên quá ngắn (a.txt, 1.jpg) – dễ nhầm
            for b := a + 1 to j do
            begin
              nb := norm[ks[b].Idx];
              // đã sắp theo độ dài: chênh quá thì các tên sau càng dài hơn
              if (Length(nb) - Length(na)) * 100 > (100 - minSim) * Max(Length(na), Length(nb)) then
                Break;
              if Find(par, ks[a].Idx) = Find(par, ks[b].Idx) then
                Continue;
              // cùng gốc, khác ngày / số phiên bản = chuỗi sao lưu (kiểu tìm riêng), không gộp vào tên gần giống
              if (stampKey[ks[a].Idx] <> '') and (stampKey[ks[b].Idx] <> '') and (stampKey[ks[a].Idx] <> stampKey[ks[b].Idx]) then
                Continue;
              sc := NameSimilarity(na, nb);
              if sc >= minSim then
              begin
                par[Find(par, ks[b].Idx)] := Find(par, ks[a].Idx);
                scoreOf[ks[a].Idx] := Min(scoreOf[ks[a].Idx], sc);
                scoreOf[ks[b].Idx] := Min(scoreOf[ks[b].Idx], sc);
              end;
            end;
          end;
        i := j + 1;
      end;
    end;
    // 3. gom theo gốc union-find
    for i := 0 to n - 1 do
    begin
      ks[i].Key := Format('%.10d', [Find(par, i)]);
      ks[i].Idx := i;
    end;
    SortKeyed(ks);
  end;

  // các khoá trùng ≥ 2 file → một nhóm
  dirs := TStringList.Create;
  try
    dirs.Sorted := True;
    dirs.Duplicates := dupIgnore;
    i := 0;
    while i < n do
    begin
      if (Cancel <> nil) and Cancel^ then
      begin
        R.Partial := True;
        Break;
      end;
      j := i;
      while (j + 1 < n) and (ks[j + 1].Key = ks[i].Key) do
        Inc(j);
      if (j > i) and (ks[i].Key <> '') then
      begin
        SetLength(members, j - i + 1);
        dirs.Clear;
        score := 100;
        for k := i to j do
        begin
          members[k - i] := ks[k].Idx;
          if R.Opt.Mode = DM_SERIES then
            with Cands[ks[k].Idx] do
              // chuỗi: đếm số mốc / phiên bản khác nhau ("Quý 3" ở hai thư mục không phải chuỗi sao lưu)
              if StampFromName then dirs.Add(FloatToStr(Stamp) + '/' + IntToStr(Ver)) else dirs.Add('/' + IntToStr(Ver))
          else
            dirs.Add(LowerCase(ExtractFileDir(Cands[ks[k].Idx].Path)));
          if (R.Opt.Mode = DM_SIMILAR) then
            score := Min(score, scoreOf[ks[k].Idx]);
        end;
        // trùng tên: phải ở ít nhất 2 thư mục (cùng thư mục thì hệ thống không cho trùng tên); chuỗi: ≥ 2 mốc khác nhau
        if not (R.Opt.Mode in [DM_NAME, DM_SERIES]) or (dirs.Count > 1) then
        begin
          key := ks[i].Key;
          if R.Opt.Mode = DM_SIMILAR then
            key := norm[members[0]]
          else if R.Opt.Mode = DM_SERIES then
          begin
            key := Copy(key, LastDelimiter('|', Copy(key, 1, LastDelimiter('|', key) - 1)) + 1, MaxInt);
            key := StringReplace(key, '|', '.', []);
          end
          else
            key := ExtractFileName(Cands[members[0]].Path);
          AddGroup(R, Cands, members, R.Opt.Mode, key, score);
        end;
      end;
      i := j + 1;
    end;
  finally
    dirs.Free;
  end;
  R.Candidates := 0;
  for i := 0 to High(R.Groups) do
    Inc(R.Candidates, Length(R.Groups[i].Files));
  if R.Opt.Mode = DM_SERIES then
  begin
    ApplySeriesPolicy(R, R.Opt.Series, Now);
    for i := 0 to High(R.Groups) do
      R.Groups[i].Health := SeriesHealth(R.Groups[i], Now);
  end
  else
    R.ApplyKeep(R.Opt.Keep, R.Opt.PreferDir);
  R.SortGroups;
  R.ElapsedMs := GetTickCount64 - t0;
  R.When := Now;
end;

{ ---------- chuỗi sao lưu ---------- }

{ file mới → cũ (theo mốc trong tên / ngày sửa, rồi số phiên bản) }
procedure SortSeries(var F: TDupFileArray);
var
  i, j: Integer;
  t: TDupFile;

  function Newer(const A, B: TDupFile): Boolean;
  begin
    if A.StampFromName or B.StampFromName then
    begin
      if A.Stamp <> B.Stamp then
        Exit(A.Stamp > B.Stamp);
    end
    else if A.Ver <> B.Ver then
      Exit(A.Ver > B.Ver);
    if A.MTime <> B.MTime then
      Exit(A.MTime > B.MTime);
    Result := CompareText(A.Path, B.Path) > 0;
  end;

begin
  for i := 1 to High(F) do
  begin
    t := F[i];
    j := i - 1;
    while (j >= 0) and Newer(t, F[j]) do
    begin
      F[j + 1] := F[j];
      Dec(j);
    end;
    F[j + 1] := t;
  end;
end;

function FileTime(const F: TDupFile): TDateTime;
begin
  if F.StampFromName then
    Result := F.Stamp
  else
    Result := F.MTime;
end;

procedure ApplySeriesPolicy(R: TDupResult; const P: TSeriesPolicy; NowT: TDateTime);
var
  g, i, keepN: Integer;
  periods: TStringList;

  procedure KeepNewestPer(const Fmt: string; Count: Integer);
  var
    i: Integer;
    k: string;
  begin
    if Count <= 0 then
      Exit;
    periods.Clear;
    for i := 0 to High(R.Groups[g].Files) do
      with R.Groups[g].Files[i] do
      begin
        if Fmt = 'week' then
          k := IntToStr(YearOf(FileTime(R.Groups[g].Files[i]))) + '-' + IntToStr(WeekOf(FileTime(R.Groups[g].Files[i])))
        else
          k := FormatDateTime(Fmt, FileTime(R.Groups[g].Files[i]));
        if periods.IndexOf(k) >= 0 then
          Continue;
        if periods.Count >= Count then
          Break;
        periods.Add(k);
        Keep := True;   // bản mới nhất của chu kỳ (danh sách đã sắp mới → cũ)
      end;
  end;

begin
  periods := TStringList.Create;
  try
    for g := 0 to High(R.Groups) do
    begin
      if R.Groups[g].Kind <> DM_SERIES then
        Continue;
      SortSeries(R.Groups[g].Files);
      for i := 0 to High(R.Groups[g].Files) do
        with R.Groups[g].Files[i] do
        begin
          Keep := False;
          Mark := False;
        end;
      case P.Mode of
        RET_AGE:
          begin
            keepN := Max(1, P.MinKeep);
            for i := 0 to High(R.Groups[g].Files) do
              with R.Groups[g].Files[i] do
                Keep := (i < keepN) or (DaysBetween(NowT, FileTime(R.Groups[g].Files[i])) <= P.AgeDays);
          end;
        RET_GFS:
          begin
            R.Groups[g].Files[0].Keep := True;
            KeepNewestPer('yyyy-mm-dd', P.Daily);
            KeepNewestPer('week', P.Weekly);
            KeepNewestPer('yyyy-mm', P.Monthly);
            KeepNewestPer('yyyy', P.Yearly);
          end;
      else
        for i := 0 to High(R.Groups[g].Files) do
          R.Groups[g].Files[i].Keep := i < Max(1, P.KeepN);
      end;
    end;
  finally
    periods.Free;
  end;
end;

function SeriesHealth(const G: TDupGroup; NowT: TDateTime): string;
var
  n, i, gaps: Integer;
  diffs: array of Double;
  med, avg, age: Double;
  sizes: array of Int64;
  msz: Int64;
  w: TStringList;
  t: TDupFile;
  per: string;

  function Median(var A: array of Double): Double;
  var
    i, j: Integer;
    x: Double;
  begin
    for i := 1 to High(A) do
    begin
      x := A[i];
      j := i - 1;
      while (j >= 0) and (A[j] > x) do
      begin
        A[j + 1] := A[j];
        Dec(j);
      end;
      A[j + 1] := x;
    end;
    Result := A[Length(A) div 2];
  end;

begin
  Result := '';
  n := Length(G.Files);
  if (n < 3) or (G.Kind <> DM_SERIES) then
    Exit;
  w := TStringList.Create;
  try
    // khoảng cách giữa các bản (danh sách đã sắp mới → cũ)
    SetLength(diffs, n - 1);
    for i := 0 to n - 2 do
      diffs[i] := FileTime(G.Files[i]) - FileTime(G.Files[i + 1]);
    med := Median(diffs);
    if med >= 1 / 48 then
    begin
      age := NowT - FileTime(G.Files[0]);
      if age > Max(2 * med, 2) then
      begin
        if med < 1.5 then
          per := _('mỗi ngày')
        else
          per := Format(_('%d ngày'), [Round(med)]);
        w.Add(Format(_('bản mới nhất đã %d ngày (thường %s một lần) – lịch sao lưu có thể đã ngừng'), [Round(age), per]));
      end;
      gaps := 0;
      for i := 0 to n - 2 do
        if FileTime(G.Files[i]) - FileTime(G.Files[i + 1]) > 2.5 * med then
          Inc(gaps, Max(1, Round((FileTime(G.Files[i]) - FileTime(G.Files[i + 1])) / med) - 1));
      if gaps > 0 then
        w.Add(Format(_('thiếu khoảng %d lần sao lưu trong chuỗi'), [gaps]));
    end;
    // cỡ bất thường: 0 byte hoặc < 50% trung vị
    SetLength(sizes, n);
    for i := 0 to n - 1 do
      sizes[i] := G.Files[i].Size;
    SetLength(diffs, n);
    for i := 0 to n - 1 do
      diffs[i] := sizes[i];
    msz := Round(Median(diffs));
    avg := msz;
    for i := 0 to n - 1 do
    begin
      t := G.Files[i];
      if (avg > 0) and ((t.Size = 0) or (t.Size < avg * 0.5)) then
      begin
        w.Add(Format(_('bản %s nhỏ bất thường (%s so với thường %s) – có thể hỏng'),
          [FormatDateTime('dd"/"mm"/"yyyy', FileTime(t)), FmtSize(t.Size), FmtSize(msz)]));
        Break;
      end;
    end;
    for i := 0 to w.Count - 1 do
      if Result = '' then
        Result := w[i]
      else
        Result := Result + ' · ' + w[i];
  finally
    w.Free;
  end;
end;

function SeriesPolicyText(const P: TSeriesPolicy): string;
begin
  case P.Mode of
    RET_AGE: Result := Format(_('giữ bản trong %d ngày gần nhất (tối thiểu %d bản)'), [P.AgeDays, Max(1, P.MinKeep)]);
    RET_GFS: Result := Format(_('GFS: %d ngày · %d tuần · %d tháng · %d năm'), [P.Daily, P.Weekly, P.Monthly, P.Yearly]);
  else
    Result := Format(_('giữ %d bản mới nhất'), [Max(1, P.KeepN)]);
  end;
end;

function ParseSeriesPolicy(const S: string; var P: TSeriesPolicy): Boolean;
var
  parts: TStringList;
  i, v: Integer;
  t: string;
begin
  Result := False;
  t := LowerCase(Trim(S));
  if t = '' then
    Exit;
  parts := TStringList.Create;
  try
    if Pos('keep:', t) = 1 then
    begin
      v := StrToIntDef(Copy(t, 6, MaxInt), 0);
      if v < 1 then Exit;
      P.Mode := RET_KEEPN;
      P.KeepN := v;
      Exit(True);
    end;
    if Pos('age:', t) = 1 then
    begin
      parts.CommaText := Copy(t, 5, MaxInt);
      if parts.Count < 1 then Exit;
      v := StrToIntDef(parts[0], 0);
      if v < 1 then Exit;
      P.Mode := RET_AGE;
      P.AgeDays := v;
      P.MinKeep := 3;
      if parts.Count > 1 then
        P.MinKeep := Max(1, StrToIntDef(parts[1], 3));
      Exit(True);
    end;
    parts.CommaText := t;
    P.Daily := 0; P.Weekly := 0; P.Monthly := 0; P.Yearly := 0;
    for i := 0 to parts.Count - 1 do
    begin
      t := Trim(parts[i]);
      if Length(t) < 2 then Exit;
      v := StrToIntDef(Copy(t, 1, Length(t) - 1), -1);
      if v < 0 then Exit;
      case t[Length(t)] of
        'd': P.Daily := v;
        'w': P.Weekly := v;
        'm': P.Monthly := v;
        'y': P.Yearly := v;
      else
        Exit;
      end;
    end;
    P.Mode := RET_GFS;
    Result := True;
  finally
    parts.Free;
  end;
end;

function DupRunAny(Root: TDirNode; const Opt: TDupOptions; const UnitRows: TUnitRowArray; Progress: TDupProgress): TDupResult;
var
  c: TDupFileArray;
begin
  if Opt.Mode = DM_CONTENT then
  begin
    Result := DupRun(Root, Opt, UnitRows, Progress);
    Result.Ignored := DupApplyIgnore(Result);
    Exit;
  end;
  Result := TDupResult.Create;
  c := DupCollect(Root, Opt, UnitRows, Result);
  DupFindByName(c, Result, nil);
  Result.Ignored := DupApplyIgnore(Result);
end;

function IgnoreFile: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'dup-ignore.txt';
end;

function DupIgnoreKey(const G: TDupGroup): string;
begin
  if G.Kind = DM_CONTENT then
    Result := 'content|' + HashHex(G.Hash)
  else
    Result := DupModeKey(G.Kind) + '|' + LowerCase(G.Key);
end;

procedure DupIgnoreAdd(const Key: string);
var
  l: TStringList;
begin
  l := TStringList.Create;
  try
    if FileExists(IgnoreFile) then
      l.LoadFromFile(IgnoreFile);
    if l.IndexOf(Key) < 0 then
      l.Add(Key);
    while l.Count > 5000 do
      l.Delete(0);
    ForceDirectories(ExtractFileDir(IgnoreFile));
    l.SaveToFile(IgnoreFile);
  finally
    l.Free;
  end;
end;

function DupApplyIgnore(R: TDupResult): Integer;
var
  l: TStringList;
  g, k: Integer;
  keep: TDupGroupArray;
begin
  Result := 0;
  if not FileExists(IgnoreFile) then
    Exit;
  l := TStringList.Create;
  try
    l.LoadFromFile(IgnoreFile);
    l.Sorted := True;
    SetLength(keep, Length(R.Groups));
    k := 0;
    for g := 0 to High(R.Groups) do
      if l.IndexOf(DupIgnoreKey(R.Groups[g])) >= 0 then
        Inc(Result)
      else
      begin
        keep[k] := R.Groups[g];
        Inc(k);
      end;
    SetLength(keep, k);
    R.Groups := keep;
  finally
    l.Free;
  end;
end;

initialization
  InitVnMap;
end.
