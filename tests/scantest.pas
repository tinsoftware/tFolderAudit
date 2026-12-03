program scantest;
{$mode objfpc}{$H+}
uses {$IFDEF UNIX}cthreads,{$ENDIF} SysUtils, tfa_model, tfa_scan, tfa_fmt;
var j: TScanJob; o: TScanOptions;
begin
  o := DefaultScanOptions; o.Threads := StrToIntDef(ParamStr(2), 0);
  j := TScanJob.Create(ParamStr(1), o);
  j.Start; j.WaitFor;
  while not j.Done do Sleep(10);
  WriteLn(j.Root.FullPath, ' size=', FmtSize(j.Root.TotalSize), ' alloc=', FmtSize(j.Root.TotalAlloc),
    ' files=', FmtInt(j.Root.TotalFiles), ' dirs=', FmtInt(j.Root.TotalDirs), ' denied=', j.Root.DeniedCount,
    ' ms=', j.ElapsedMs, ' newest=', FmtDate(j.Root.NewestMTime));
  j.Free;
end.
