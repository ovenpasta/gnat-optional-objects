--  Interference check (pins), spike2/repro/w7.adb (W7): a user-defined Adjust
--  of a payload component of the copy releases X.Left while the deep copy of
--  X (the generated Adjust of the wrapper) holds its address: the generated
--  Adjust pins the source and the blocks it owns directly, the release
--  raises Program_Error, Y is unchanged. The partial copy leaks (decision 3
--  of the plan), hence VALGRIND-ACCESS.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
with Opt_Pin_W7_P; use Opt_Pin_W7_P;
procedure Opt_Pin_Adjust_Releases is
begin
   X := Node'(P => <>, Data => 1,
              Left => Node'(P => <>, Data => 2,
                            Left => Node'(P => <>, Data => 3, Left => null)));
   X.P.Kill := True;
   begin
      Y := X;
      Put_Line ("Y.Left.Data =" & Y.Left.Data'Image);
   exception
      when E : Program_Error => Put_Line ("Program_Error: " & Exception_Message (E));
   end;
   Put_Line ("Y is " & (if Y = null then "null" else "not null")
             & ", X.Left.Data =" & X.Left.Data'Image);
   X := null; Y := null;
end Opt_Pin_Adjust_Releases;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_w7_p.ads
--  WITH: support/opt_pin_w7_p.adb
--  VALGRIND-ACCESS
--  OUTPUT: Program_Error: opt_pin_w7_p.ads:8 finalize/adjust raised exception
--  OUTPUT: Y is null, X.Left.Data = 2

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_w7_p.ads
--  WITH: support/opt_pin_w7_p.adb
--  VALGRIND-ACCESS
--  OUTPUT: Program_Error: opt_pin_w7_p.ads:8 finalize/adjust raised exception
--  OUTPUT: Y is null, X.Left.Data = 2
