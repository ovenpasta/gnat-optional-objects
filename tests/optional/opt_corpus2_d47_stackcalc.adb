--  Corpus 2 (tools/review7/c/src/d47_stackcalc.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Stack-based calculator and history utilities, written the way such
--  code is usually written: procedures that update an optional in place
--  (Push, Truncate, Rebalance) called with an argument computed by a query
--  function on a part of the same optional, e.g.
--     Push (S, Sum (S.Next));
--     Truncate (H, Length (H.Next) / 2);
--     Rotate_By (T, Height (T.Left) - Height (T.Right));
--  The query has returned (a scalar) before the procedure starts; no
--  reference into the optional is in use when the procedure replaces it.
--  Each step runs in its own handler and reports the outcome.

with Ada.Text_IO;    use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;

procedure Opt_Corpus2_D47_Stackcalc is

   type Cell is record
      V    : Integer;
      Next : null or Cell;
   end record;
   subtype Stack is null or Cell;

   procedure Push (S : in out Stack; V : Integer) is
   begin
      S := Cell'(V, S);
   end Push;

   procedure Pop (S : in out Stack) is
   begin
      S := S.Next;
   end Pop;

   function Top (S : Stack) return Integer is (S.V);
   function Sum (S : Stack) return Integer is (if S = null then 0 else S.V + Sum (S.Next));
   function Length (S : Stack) return Natural is
     (if S = null then 0 else 1 + Length (S.Next));
   function Image (S : Stack) return String is
     (if S = null then "" else S.V'Image & Image (S.Next));

   procedure Truncate (S : in out Stack; Keep : Natural) is
   begin
      if Keep = 0 then
         S := null;
      elsif S /= null then
         Truncate (S.Next, Keep - 1);
      end if;
   end Truncate;

   --  RPN evaluation with temporaries (the natural Ada way)
   function RPN (Prog : String) return Integer is
      S : Stack;
      A, B : Integer;
   begin
      for C of Prog loop
         case C is
            when '0' .. '9' =>
               Push (S, Character'Pos (C) - Character'Pos ('0'));
            when '+' | '-' | '*' =>
               B := Top (S); Pop (S);
               A := Top (S); Pop (S);
               Push (S, (case C is when '+' => A + B, when '-' => A - B,
                                   when others => A * B));
            when 'd' =>                    --  dup
               Push (S, Top (S));
            when 's' =>                    --  replace by sum of the rest
               Push (S, Sum (S.Next));
            when others =>
               null;
         end case;
      end loop;
      return Top (S);
   end RPN;

   type Tree is record
      Key         : Integer;
      Left, Right : null or Tree;
   end record;
   subtype T_Opt is null or Tree;

   function Height (T : T_Opt) return Natural is
     (if T = null then 0 else 1 + Natural'Max (Height (T.Left), Height (T.Right)));

   procedure Rotate_By (T : in out T_Opt; Skew : Integer) is
      N : T_Opt;
   begin
      if Skew > 1 then           --  rotate right
         N := T.Left;
         T.Left := N.Right;
         N.Right := T;
         T := N;
      elsif Skew < -1 then       --  rotate left
         N := T.Right;
         T.Right := N.Left;
         N.Left := T;
         T := N;
      end if;
   end Rotate_By;

   procedure Step (Name : String; P : not null access procedure) is
   begin
      P.all;
   exception
      when E : Program_Error =>
         Put_Line (Name & ": " & Exception_Message (E));
   end Step;

   H : Stack;
   T : T_Opt;

   procedure Step_1 is
   begin
      Put_Line ("1 rpn 34+2*d* =" & RPN ("34+2*d*")'Image);
   end Step_1;

   procedure Step_2 is
   begin
      Put_Line ("2 rpn 123s =" & RPN ("123s")'Image);
   end Step_2;

   procedure Step_3 is
   begin
      for I in 1 .. 8 loop
         Push (H, I);
      end loop;
      Truncate (H, Length (H.Next) / 2);
      Put_Line ("3 truncated:" & Image (H));
   end Step_3;

   procedure Step_4 is
   begin
      H := Cell'(1, null);
      Truncate (H, Length (H.Next));      --  keeps nothing
      Put_Line ("4 cleared " & Boolean'Image (H = null));
   end Step_4;

   procedure Step_5 is
   begin
      T := Tree'(5, Tree'(3, Tree'(1, null, null), null), null);
      Rotate_By (T, Height (T.Left) - Height (T.Right));
      Put_Line ("5 new root" & T.Key'Image & " height" & Height (T)'Image);
   end Step_5;

   procedure Step_6 is
      Depth : Natural;
   begin
      T := Tree'(5, Tree'(3, Tree'(1, null, null), null), null);
      Depth := Height (T.Left) - Height (T.Right);   --  same, via a temporary
      Rotate_By (T, Depth);
      Put_Line ("6 new root" & T.Key'Image & " height" & Height (T)'Image);
   end Step_6;

begin
   Step ("1", Step_1'Access);
   Step ("2", Step_2'Access);
   Step ("3", Step_3'Access);
   Step ("4", Step_4'Access);
   Step ("5", Step_5'Access);
   Step ("6", Step_6'Access);
end Opt_Corpus2_D47_Stackcalc;

--  TEST: run -gnatX0 -gnatwJ
--  VALGRIND
--  OUTPUT: 1 rpn 34+2*d* = 196
--  OUTPUT: 2 rpn 123s = 3
--  OUTPUT: 3 truncated: 8 7 6
--  OUTPUT: 4 cleared TRUE
--  OUTPUT: 5 new root 3 height 2
--  OUTPUT: 6 new root 3 height 2

--  TEST: run -gnatX0 -O2 -gnatwJ
--  VALGRIND
--  OUTPUT: 1 rpn 34+2*d* = 196
--  OUTPUT: 2 rpn 123s = 3
--  OUTPUT: 3 truncated: 8 7 6
--  OUTPUT: 4 cleared TRUE
--  OUTPUT: 5 new root 3 height 2
--  OUTPUT: 6 new root 3 height 2

--  TEST: run -gnatX0 -gnatp -gnatwJ
--  OUTPUT: 1 rpn 34+2*d* = 196
--  OUTPUT: 2 rpn 123s = 3
--  OUTPUT: 3 truncated: 8 7 6
--  OUTPUT: 4 cleared TRUE
--  OUTPUT: 5 new root 3 height 2
--  OUTPUT: 6 new root 3 height 2

--  TEST: run -gnatX0 -gnatp -O2 -gnatwJ
--  OUTPUT: 1 rpn 34+2*d* = 196
--  OUTPUT: 2 rpn 123s = 3
--  OUTPUT: 3 truncated: 8 7 6
--  OUTPUT: 4 cleared TRUE
--  OUTPUT: 5 new root 3 height 2
--  OUTPUT: 6 new root 3 height 2
