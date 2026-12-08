--  Existing legal Ada that uses NULL, NOT NULL and OR in many contexts must
--  keep compiling and running unchanged, with and without -gnatX0.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Regress is
   type Node;
   type Node_Ptr is access all Node;
   type Node is record
      Value : Integer;
      Next  : Node_Ptr := null;
   end record;

   subtype Non_Null_Ptr is not null Node_Ptr;
   type Const_Ptr is access constant Node;
   type NN_Ptr is not null access all Node;

   type Empty is null record;
   type Root is tagged null record;
   type Child is new Root with null record;

   type Proc_Ptr is access procedure;
   type Func_Ptr is access function (P : Node_Ptr) return Boolean;
   type NN_Func_Ptr is not null access function (P : Node_Ptr) return Boolean;

   type Variant (K : Integer := 0) is record
      case K is
         when 0 => null;
         when others => V : Integer;
      end case;
   end record;

   procedure Do_Nothing is null;
   procedure Do_Nothing_2 (X : Integer) is null;

   function Is_Null (P : Node_Ptr) return Boolean is (P = null);

   function Either (A, B : Node_Ptr) return Boolean is
     (A = null or B = null);

   function First_Non_Null (A, B : Node_Ptr) return Node_Ptr is
     (if A /= null then A else B);

   function Get (P : not null Node_Ptr) return Integer is (P.Value);

   function Make (V : Integer; Next : Node_Ptr := null)
     return not null Node_Ptr is (new Node'(Value => V, Next => Next));

   function Null_Result return Node_Ptr is
   begin
      return null;
   end Null_Result;

   function Anon (P : access Node) return access Node is (P);

   function Count_Nulls (A : not null access Node; B : access Node)
     return Natural
   is
      N : Natural := 0;
   begin
      if B = null or A.Next = null then
         N := N + 1;
      end if;
      return N;
   end Count_Nulls;

   Head    : Node_Ptr := null;
   NN      : not null Node_Ptr := Make (1);
   NN2     : constant not null Node_Ptr := NN;
   C       : constant Node_Ptr := null;
   Al      : aliased Node_Ptr := null;
   Al_NN   : aliased not null Node_Ptr := NN;
   CP      : Const_Ptr := null;
   Arr     : array (1 .. 3) of Node_Ptr := (others => null);
   B1, B2  : Boolean := False;
   B3      : Boolean := C = null or B1;
   Fp      : Proc_Ptr := null;
   Ff      : Func_Ptr := Is_Null'Access;
   Fnn     : constant NN_Func_Ptr := Is_Null'Access;
   E       : Empty;
   Ch      : Child;
   Var     : Variant;
   Count   : Integer := 0;
   Ren     : Node_Ptr renames Head;
   Ren_NN  : not null Node_Ptr renames NN;
   An      : access Node := null;

   task Server is
      entry Ping;
   end Server;

   task body Server is
   begin
      loop
         select
            accept Ping do
               null;
            end Ping;
         or
            terminate;
         end select;
      end loop;
   end Server;

   protected Gate is
      entry Wait;
      procedure Open;
   private
      Is_Open : Boolean := False;
   end Gate;

   protected body Gate is
      entry Wait when Is_Open or C = null is
      begin
         null;
      end Wait;

      procedure Open is
      begin
         Is_Open := True;
      end Open;
   end Gate;

begin
   null;
   Do_Nothing;
   Do_Nothing_2 (1);
   Head := Make (2, Head);
   Head := Make (3, Head);

   declare
      P : Node_Ptr := Head;
   begin
      while P /= null loop
         Count := Count + P.Value;
         P := P.Next;
      end loop;
   end;
   Put_Line ("sum" & Count'Image);

   B1 := Head = null or Count > 0;
   B2 := Head = null or else Count > 100;
   Put_Line ("b1 " & B1'Image & " b2 " & B2'Image & " b3 " & B3'Image);

   if C = null or Fp = null then
      Put_Line ("nulls ok");
   end if;

   if Head in null or B2 then
      Put_Line ("wrong");
   else
      Put_Line ("membership ok");
   end if;

   Put_Line ("either " & Either (Head, null)'Image
             & " get " & Get (NN)'Image
             & " first " & First_Non_Null (null, NN).Value'Image
             & " res " & Is_Null (Null_Result)'Image
             & " ff " & Ff (null)'Image
             & " fnn " & Fnn (Head)'Image
             & " anon " & Boolean'(Anon (null) = null)'Image
             & " count " & Count_Nulls (NN, null)'Image);

   Arr (2) := Head;
   for P of Arr loop
      if P = null or else P.Value > 0 then
         Count := Count + 1;
      end if;
   end loop;
   Put_Line ("count" & Count'Image);

   case Count is
      when 0 => null;
      when others => Put_Line ("case ok");
   end case;

   declare
      Done : Boolean := False;
   begin
      loop
         exit when Done or Ren = null;
         Done := True;
      end loop;
   end;

   pragma Assert (NN2 /= null or C = null);
   CP := Const_Ptr (Ren_NN);
   Al := Al_NN;
   An := Al;
   Put_Line ("cp" & CP.Value'Image & " an" & An.Value'Image
             & " var" & Var.K'Image & " ch "
             & Boolean'(Ch in Root'Class)'Image
             & " e " & Boolean'(E = (null record))'Image);

   Server.Ping;
   Gate.Open;
   Gate.Wait;
   Put_Line ("done");
end Opt_Regress;

--  TEST: run
--  OUTPUT: sum 5
--  OUTPUT: b1 TRUE b2 FALSE b3 TRUE
--  OUTPUT: nulls ok
--  OUTPUT: membership ok
--  OUTPUT: either TRUE get  1 first  1 res TRUE ff TRUE fnn FALSE anon TRUE count  1
--  OUTPUT: count 8
--  OUTPUT: case ok
--  OUTPUT: cp 1 an 1 var 0 ch TRUE e TRUE
--  OUTPUT: done

--  TEST: run -gnatX0
--  OUTPUT: sum 5
--  OUTPUT: b1 TRUE b2 FALSE b3 TRUE
--  OUTPUT: nulls ok
--  OUTPUT: membership ok
--  OUTPUT: either TRUE get  1 first  1 res TRUE ff TRUE fnn FALSE anon TRUE count  1
--  OUTPUT: count 8
--  OUTPUT: case ok
--  OUTPUT: cp 1 an 1 var 0 ch TRUE e TRUE
--  OUTPUT: done

--  TEST: run -gnat2012 -gnata
--  OUTPUT: sum 5
--  OUTPUT: b1 TRUE b2 FALSE b3 TRUE
--  OUTPUT: nulls ok
--  OUTPUT: membership ok
--  OUTPUT: either TRUE get  1 first  1 res TRUE ff TRUE fnn FALSE anon TRUE count  1
--  OUTPUT: count 8
--  OUTPUT: case ok
--  OUTPUT: cp 1 an 1 var 0 ch TRUE e TRUE
--  OUTPUT: done
