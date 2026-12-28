{ SPDX-License-Identifier: LGPL-2.1-or-later }
{ Runs inside Altium (Scripting System) and times single commands without any screen reading. }
{ Input: C:\altbench\job.txt, line 1 = file. Output: inner.csv (test,ms,note), then inner.done. }
Const
  Root = 'C:\altbench\';

Var
  Lines : TStringList;
  T0    : TDateTime;

Function JobFile : String;
Var L : TStringList;
Begin
  L := TStringList.Create;
  L.LoadFromFile(Root + 'job.txt');
  Result := Root + 'work\' + L[0];
  L.Free;
End;

Procedure Tic;
Begin
  T0 := Now;
End;

Procedure Toc(Name : String; Count : Integer);
Begin
  Lines.Add(Name + ',' + IntToStr(Round((Now - T0) * 86400000 / Count)) + ',average of ' + IntToStr(Count));
  Lines.SaveToFile(Root + 'inner.csv');
End;

Procedure Fail(Name, Why : String);
Begin
  Lines.Add(Name + ',-1,' + Why);
  Lines.SaveToFile(Root + 'inner.csv');
End;

Procedure Done;
Begin
  Lines.SaveToFile(Root + 'inner.csv');
  Lines.SaveToFile(Root + 'inner.done');
  Lines.Free;
End;

Procedure Proc(Name, K1, V1, K2, V2 : String);
Begin
  ResetParameters;
  If K1 <> '' Then AddStringParameter(K1, V1);
  If K2 <> '' Then AddStringParameter(K2, V2);
  RunProcess(Name);
End;

{ 20 redraws and 20 zoom steps of the document that is open }
Procedure DrawLoop(Name, ZoomCmd, ZoomIn, ZoomOut : String);
Var I : Integer;
Begin
  Tic;
  For I := 1 To 20 Do
  Begin
    Proc(ZoomCmd, 'Action', 'Redraw', '', '');
    Application.ProcessMessages;
  End;
  Toc(Name + '.redraw', 20);
  Tic;
  For I := 1 To 20 Do
  Begin
    If I <= 10 Then Proc(ZoomCmd, 'Action', ZoomIn, '', '') Else Proc(ZoomCmd, 'Action', ZoomOut, '', '');
    Application.ProcessMessages;
  End;
  Toc(Name + '.zoom_step', 20);
End;

Procedure Sheet;
Var D : IServerDocument; I : Integer; F : String;
Begin
  Lines := TStringList.Create;
  F := JobFile;
  Tic;
  D := Client.OpenDocument('SCH', F);
  If D = Nil Then Fail('inner.sch.open', 'cannot open ' + F)
  Else
  Begin
    Client.ShowDocument(D);
    Application.ProcessMessages;
    Toc('inner.sch.open', 1);
    Proc('Sch:Zoom', 'Action', 'All', '', '');
    DrawLoop('inner.sch', 'Sch:Zoom', 'ZoomIn', 'ZoomOut');
  End;
  Done;
End;

Procedure Board;
Var D : IServerDocument; I : Integer; F : String;
Begin
  Lines := TStringList.Create;
  F := JobFile;
  Tic;
  D := Client.OpenDocument('PCB', F);
  If D = Nil Then Fail('inner.pcb.open', 'cannot open ' + F)
  Else
  Begin
    Client.ShowDocument(D);
    Application.ProcessMessages;
    Toc('inner.pcb.open', 1);
    Proc('PCB:SwitchTo2D', '', '', '', '');
    Proc('PCB:Zoom', 'Action', 'All', 'Target', 'All');
    Application.ProcessMessages;
    DrawLoop('inner.pcb2d', 'PCB:Zoom', 'In', 'Out');
    Tic;
    Proc('PCB:SwitchTo3D', '', '', '', '');
    Application.ProcessMessages;
    Toc('inner.pcb.switch_3d_first', 1);
    DrawLoop('inner.pcb3d', 'PCB:Zoom', 'In', 'Out');
    Tic;
    For I := 1 To 5 Do
    Begin
      Proc('PCB:SwitchTo2D', '', '', '', '');
      Application.ProcessMessages;
      Proc('PCB:SwitchTo3D', '', '', '', '');
      Application.ProcessMessages;
    End;
    Toc('inner.pcb.switch_2d_3d', 10);
    Proc('PCB:SwitchTo2D', '', '', '', '');
  End;
  Done;
End;

{ Mostly processor work: polygons and saving. The board is a throwaway copy. }
Procedure Work;
Var D : IServerDocument; F : String;
Begin
  Lines := TStringList.Create;
  F := JobFile;
  D := Client.OpenDocument('PCB', F);
  If D = Nil Then Fail('inner.pcb.repour', 'cannot open ' + F)
  Else
  Begin
    Client.ShowDocument(D);
    Tic;
    Proc('PCB:ChangeObject', 'ContextObject', 'Polygon', 'Action', 'RepourAllPolygons');
    Application.ProcessMessages;
    Toc('inner.pcb.repour', 1);
    D.Modified := True;
    Tic;
    Proc('WorkspaceManager:SaveObject', 'ObjectKind', 'Document', 'FileName', F);
    Toc('inner.pcb.save', 1);
  End;
  Done;
End;

Procedure Compile;
Begin
  Lines := TStringList.Create;
  Tic;
  Proc('WorkspaceManager:Compile', 'Action', 'Recompile', 'ObjectKind', 'Project');
  Toc('inner.project.compile', 1);
  Done;
End;

{ Every run starts without the documents of the last one. The copies are thrown away, nothing is saved. }
Procedure CloseAll;
Begin
  Lines := TStringList.Create;
  Tic;
  Proc('WorkspaceManager:CloseObject', 'ObjectKind', 'All', '', '');
  Application.ProcessMessages;
  Toc('inner.close_all', 1);
  Done;
End;
