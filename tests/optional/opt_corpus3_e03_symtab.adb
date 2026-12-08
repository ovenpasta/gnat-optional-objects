--  Review 8 corpus program (tools/review8/c/src/e03_symtab.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Symbol table with nested scopes for a toy compiler front end. The scope
--  stack is an optional linked list (innermost first); each scope holds an
--  optional binary search tree of symbols, and each symbol an optional
--  type description (record types carry an optional field list). A script
--  of declarations and uses is processed: lookups go outwards through the
--  scopes, uses are counted in place, shadowing and unused symbols are
--  reported on scope exit, symbols can be undeclared (BST delete), and the
--  whole table can be snapshotted and restored.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions;

procedure Opt_Corpus3_E03_Symtab is

   subtype Name is String (1 .. 12);

   function Pad (S : String) return Name is
      R : Name := (others => ' ');
   begin
      R (1 .. S'Length) := S;
      return R;
   end Pad;

   function Trim (N : Name) return String is
      L : Natural := N'Last;
   begin
      while L > 0 and then N (L) = ' ' loop
         L := L - 1;
      end loop;
      return N (1 .. L);
   end Trim;

   type Field is record
      Field_Name : Name;
      Type_Name  : Name;
      Offset     : Natural;
      Next       : null or Field;
   end record;
   subtype Field_List is null or Field;

   type Type_Info is record
      Base   : Name;
      Size   : Positive;
      Fields : Field_List;
   end record;

   type Sym_Kind is (K_Var, K_Const, K_Type, K_Proc);

   type Symbol is record
      Id          : Name;
      Kind        : Sym_Kind;
      Info        : null or Type_Info;
      Value       : Integer := 0;
      Uses        : Natural := 0;
      Line        : Positive;
      Left, Right : null or Symbol;
   end record;
   subtype Sym_Tree is null or Symbol;

   type Scope is record
      Level   : Natural;
      Label   : Name;
      Symbols : Sym_Tree;
      Count   : Natural := 0;
      Outer   : null or Scope;
   end record;
   subtype Scope_Stack is null or Scope;

   Duplicate, Undefined, Bad_Command : exception;

   Top       : Scope_Stack;
   Line_No   : Natural := 0;
   Warnings  : Natural := 0;

   ----------------------
   -- Tree operations --
   ----------------------

   procedure Insert (T : in out Sym_Tree; S : Symbol) is
   begin
      if T = null then
         T := S;
      elsif S.Id < T.Id then
         Insert (T.Left, S);
      elsif S.Id > T.Id then
         Insert (T.Right, S);
      else
         raise Duplicate with Trim (S.Id) & " already declared at line"
           & T.Line'Image;
      end if;
   end Insert;

   function Find (T : Sym_Tree; Id : Name) return Sym_Tree is
     (if T = null then null
      elsif Id < T.Id then Find (T.Left, Id)
      elsif Id > T.Id then Find (T.Right, Id)
      else T);

   function Contains (T : Sym_Tree; Id : Name) return Boolean is
      Cur : Sym_Tree := T;
   begin
      while Cur /= null loop
         if Id = Cur.Id then
            return True;
         end if;
         Cur := (if Id < Cur.Id then Cur.Left else Cur.Right);
      end loop;
      return False;
   end Contains;

   function Min_Of (T : Symbol) return Symbol is
     (if T.Left = null then T else Min_Of (T.Left));

   procedure Remove (T : in out Sym_Tree; Id : Name) is
   begin
      if T = null then
         raise Undefined with Trim (Id) & " not declared in this scope";
      elsif Id < T.Id then
         Remove (T.Left, Id);
      elsif Id > T.Id then
         Remove (T.Right, Id);
      elsif T.Left = null then
         T := T.Right;
      elsif T.Right = null then
         T := T.Left;
      else
         declare
            M : Symbol := Min_Of (T.Right);
         begin
            Remove (T.Right, M.Id);
            M.Left := T.Left;
            M.Right := T.Right;
            T := M;
         end;
      end if;
   end Remove;

   function Size (T : Sym_Tree) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   procedure Mark_Use (T : in out Sym_Tree; Id : Name; Found : out Boolean) is
   begin
      if T = null then
         Found := False;
      elsif Id < T.Id then
         Mark_Use (T.Left, Id, Found);
      elsif Id > T.Id then
         Mark_Use (T.Right, Id, Found);
      else
         T.Uses := T.Uses + 1;
         Found := True;
      end if;
   end Mark_Use;

   -----------------------
   -- Scope operations --
   -----------------------

   procedure Enter (Label : String) is
      Lvl : constant Natural := (if Top = null then 0 else Top.Level + 1);
   begin
      Top := Scope'(Level => Lvl, Label => Pad (Label), Symbols => null,
                    Count => 0, Outer => Top);
      Put_Line ("enter " & Label & " (level" & Lvl'Image & ")");
   end Enter;

   procedure Report_Unused (T : Sym_Tree) is
   begin
      if T /= null then
         Report_Unused (T.Left);
         if T.Uses = 0 and then T.Kind in K_Var | K_Const then
            Put_Line ("  warning: " & Trim (T.Id) & " declared at line"
                      & T.Line'Image & " is never used");
            Warnings := Warnings + 1;
         end if;
         Report_Unused (T.Right);
      end if;
   end Report_Unused;

   procedure Leave is
   begin
      if Top = null then
         raise Bad_Command with "no scope to leave";
      end if;
      Report_Unused (Top.Symbols);
      Put_Line ("leave " & Trim (Top.Label) & " with" & Top.Count'Image
                & " symbols");
      Top := Top.Outer;
   end Leave;

   function Lookup (S : Scope_Stack; Id : Name) return Sym_Tree is
   begin
      if S = null then
         return null;
      end if;
      declare
         R : constant Sym_Tree := Find (S.Symbols, Id);
      begin
         if R /= null then
            return R;
         end if;
      end;
      return Lookup (S.Outer, Id);
   end Lookup;

   function Level_Of (S : Scope_Stack; Id : Name) return Integer is
     (if S = null then -1
      elsif Contains (S.Symbols, Id) then S.Level
      else Level_Of (S.Outer, Id));

   procedure Use_Symbol (S : in out Scope_Stack; Id : Name) is
      Found : Boolean;
   begin
      if S = null then
         raise Undefined with Trim (Id) & " is not declared";
      end if;
      Mark_Use (S.Symbols, Id, Found);
      if not Found then
         Use_Symbol (S.Outer, Id);
      end if;
   end Use_Symbol;

   procedure Declare_Symbol (S : Symbol) is
   begin
      if Top = null then
         raise Bad_Command with "no open scope";
      end if;
      if Top.Outer /= null and then Lookup (Top.Outer, S.Id) /= null then
         Put_Line ("  note: " & Trim (S.Id) & " shadows level"
                   & Level_Of (Top.Outer, S.Id)'Image);
      end if;
      Insert (Top.Symbols, S);
      Top.Count := Top.Count + 1;
   end Declare_Symbol;

   function Type_Of (Id : Name) return Type_Info is
      T : constant Sym_Tree := Lookup (Top, Id);
   begin
      if T = null or else T.Kind /= K_Type then
         raise Undefined with Trim (Id) & " is not a type";
      end if;
      return T.Info;
   end Type_Of;

   procedure Add_Field (L : in out Field_List; F, Ty : Name;
                        Offset : in out Natural) is
   begin
      if L = null then
         L := Field'(Field_Name => F, Type_Name => Ty, Offset => Offset,
                     Next => null);
         Offset := Offset + Type_Of (Ty).Size;
      elsif L.Field_Name = F then
         raise Duplicate with "field " & Trim (F) & " repeated";
      else
         Add_Field (L.Next, F, Ty, Offset);
      end if;
   end Add_Field;

   function Fields_Image (L : Field_List) return String is
     (if L = null then ""
      else " " & Trim (L.Field_Name) & ":" & Trim (L.Type_Name) & "@"
           & L.Offset'Image (2 .. L.Offset'Image'Last)
           & Fields_Image (L.Next));

   function Describe (T : Symbol) return String is
     (Trim (T.Id) & " " & T.Kind'Image
      & (if T.Info = null then ""
         else " [" & Trim (T.Info.Base) & " size" & T.Info.Size'Image
              & Fields_Image (T.Info.Fields) & "]")
      & (if T.Kind = K_Const then " =" & T.Value'Image else ""));

   procedure Dump_Tree (T : Sym_Tree) is
   begin
      if T /= null then
         Dump_Tree (T.Left);
         Put_Line ("    " & Describe (T) & " uses" & T.Uses'Image);
         Dump_Tree (T.Right);
      end if;
   end Dump_Tree;

   procedure Dump_Scopes is
      S : Scope_Stack := Top;
   begin
      Put_Line ("  scopes:");
      while S /= null loop
         Put_Line ("   level" & S.Level'Image & " " & Trim (S.Label)
                   & " size" & Size (S.Symbols)'Image);
         Dump_Tree (S.Symbols);
         S := S.Outer;
      end loop;
   end Dump_Scopes;

   ----------------------
   -- Script processor --
   ----------------------

   type Words is array (1 .. 8) of Name;

   procedure Split (Line : String; W : out Words; N : out Natural) is
      I : Positive := Line'First;
   begin
      W := (others => Pad (""));
      N := 0;
      while I <= Line'Last loop
         if Line (I) = ' ' then
            I := I + 1;
         else
            declare
               Start : constant Positive := I;
            begin
               while I <= Line'Last and then Line (I) /= ' ' loop
                  I := I + 1;
               end loop;
               N := N + 1;
               W (N) := Pad (Line (Start .. I - 1));
            end;
         end if;
      end loop;
   end Split;

   procedure Execute (Line : String) is
      W : Words;
      N : Natural;
   begin
      Line_No := Line_No + 1;
      Split (Line, W, N);
      declare
         Cmd : constant String := Trim (W (1));
      begin
         if Cmd = "{" then
            Enter (Trim (W (2)));
         elsif Cmd = "}" then
            Leave;
         elsif Cmd = "var" then
            declare
               Ty : constant Type_Info := Type_Of (W (3));
            begin
               Declare_Symbol
                 ((Id => W (2), Kind => K_Var, Info => Ty, Value => 0,
                   Uses => 0, Line => Line_No, Left => null, Right => null));
            end;
         elsif Cmd = "const" then
            Declare_Symbol
              ((Id => W (2), Kind => K_Const, Info => null,
                Value => Integer'Value (W (3)), Uses => 0, Line => Line_No,
                Left => null, Right => null));
         elsif Cmd = "proc" then
            Declare_Symbol
              ((Id => W (2), Kind => K_Proc, Info => null, Value => 0,
                Uses => 0, Line => Line_No, Left => null, Right => null));
         elsif Cmd = "type" then
            declare
               Info   : Type_Info := (Base => W (3), Size => 1,
                                      Fields => null);
               Offset : Natural := 0;
            begin
               if N = 2 then
                  Info := (Base => W (2), Size => 4, Fields => null);
               elsif Trim (W (3)) = "record" then
                  for I in 4 .. N loop
                     declare
                        Item  : constant String := Trim (W (I));
                        Colon : Natural := 0;
                     begin
                        for J in Item'Range loop
                           if Item (J) = ':' then
                              Colon := J;
                           end if;
                        end loop;
                        Add_Field (Info.Fields,
                                   Pad (Item (Item'First .. Colon - 1)),
                                   Pad (Item (Colon + 1 .. Item'Last)),
                                   Offset);
                     end;
                  end loop;
                  Info.Size := Natural'Max (1, Offset);
               else
                  Info := Type_Of (W (3));
                  Info.Base := W (3);
               end if;
               Declare_Symbol
                 ((Id => W (2), Kind => K_Type, Info => Info, Value => 0,
                   Uses => 0, Line => Line_No, Left => null, Right => null));
            end;
         elsif Cmd = "use" then
            for I in 2 .. N loop
               Use_Symbol (Top, W (I));
               declare
                  S : constant Sym_Tree := Lookup (Top, W (I));
               begin
                  Put_Line ("  " & Trim (W (I)) & " -> level"
                            & Level_Of (Top, W (I))'Image & ": "
                            & Describe (S));
               end;
            end loop;
         elsif Cmd = "undef" then
            Remove (Top.Symbols, W (2));
            Top.Count := Top.Count - 1;
            Put_Line ("  removed " & Trim (W (2)));
         elsif Cmd = "dump" then
            Dump_Scopes;
         else
            raise Bad_Command with "unknown command " & Cmd;
         end if;
      end;
   exception
      when X : Duplicate | Undefined | Bad_Command =>
         Put_Line ("  line" & Line_No'Image & ": error: "
                   & Ada.Exceptions.Exception_Message (X));
   end Execute;

   type Script is array (Positive range <>) of String (1 .. 48);

   function L (S : String) return String is
      R : String (1 .. 48) := (others => ' ');
   begin
      R (1 .. S'Length) := S;
      return R;
   end L;

   Prog : constant Script :=
     (L ("{ global"),
      L ("type int"),
      L ("type bool"),
      L ("type int int"),
      L ("const max 100"),
      L ("type point record x:int y:int"),
      L ("type rect record lo:point hi:point c:bool"),
      L ("var origin point"),
      L ("proc main"),
      L ("{ main"),
      L ("var x int"),
      L ("var y int"),
      L ("var max bool"),
      L ("var r rect"),
      L ("use x y max r origin"),
      L ("use zz"),
      L ("{ block1"),
      L ("var x point"),
      L ("const k 7"),
      L ("use x k main"),
      L ("dump"),
      L ("}"),
      L ("var tmp int"),
      L ("var tmp2 int"),
      L ("var a int"),
      L ("undef tmp"),
      L ("undef y"),
      L ("undef nope"),
      L ("use x"),
      L ("var q quux"),
      L ("type pair record a:int a:int"),
      L ("dump"),
      L ("}"),
      L ("use max"),
      L ("}"),
      L ("}"));

   function Strip (S : String) return String is
      Last : Natural := S'Last;
   begin
      while Last >= S'First and then S (Last) = ' ' loop
         Last := Last - 1;
      end loop;
      return S (S'First .. Last);
   end Strip;

   Snapshot : Scope_Stack;
begin
   for I in Prog'Range loop
      if I = 17 then
         Snapshot := Top;
         Put_Line ("(snapshot taken, depth" & Snapshot.Level'Image & ")");
      end if;
      Put_Line ("> " & Strip (Prog (I)));
      Execute (Prog (I));
   end loop;
   Put_Line ("warnings:" & Warnings'Image);
   Put_Line ("table empty: " & Boolean'Image (Top = null));

   Top := Snapshot;
   Put_Line ("restored snapshot, level" & Top.Level'Image);
   Dump_Scopes;
   Line_No := 100;
   Execute ("var z point");
   Execute ("use z x");
   Execute ("}");
   Execute ("use x");
   Execute ("}");
   Execute ("}");
   Snapshot := null;
   Put_Line ("done, table empty: " & Boolean'Image (Top = null));
end Opt_Corpus3_E03_Symtab;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: > { global
--  OUTPUT: enter global (level 0)
--  OUTPUT: > type int
--  OUTPUT: > type bool
--  OUTPUT: > type int int
--  OUTPUT:   line 4: error: int already declared at line 2
--  OUTPUT: > const max 100
--  OUTPUT: > type point record x:int y:int
--  OUTPUT: > type rect record lo:point hi:point c:bool
--  OUTPUT: > var origin point
--  OUTPUT: > proc main
--  OUTPUT: > { main
--  OUTPUT: enter main (level 1)
--  OUTPUT: > var x int
--  OUTPUT: > var y int
--  OUTPUT: > var max bool
--  OUTPUT:   note: max shadows level 0
--  OUTPUT: > var r rect
--  OUTPUT: > use x y max r origin
--  OUTPUT:   x -> level 1: x K_VAR [int size 4]
--  OUTPUT:   y -> level 1: y K_VAR [int size 4]
--  OUTPUT:   max -> level 1: max K_VAR [bool size 4]
--  OUTPUT:   r -> level 1: r K_VAR [record size 20 lo:point@0 hi:point@8 c:bool@16]
--  OUTPUT:   origin -> level 0: origin K_VAR [record size 8 x:int@0 y:int@4]
--  OUTPUT: > use zz
--  OUTPUT:   line 16: error: zz is not declared
--  OUTPUT: (snapshot taken, depth 1)
--  OUTPUT: > { block1
--  OUTPUT: enter block1 (level 2)
--  OUTPUT: > var x point
--  OUTPUT:   note: x shadows level 1
--  OUTPUT: > const k 7
--  OUTPUT: > use x k main
--  OUTPUT:   x -> level 2: x K_VAR [record size 8 x:int@0 y:int@4]
--  OUTPUT:   k -> level 2: k K_CONST = 7
--  OUTPUT:   main -> level 0: main K_PROC
--  OUTPUT: > dump
--  OUTPUT:   scopes:
--  OUTPUT:    level 2 block1 size 2
--  OUTPUT:     k K_CONST = 7 uses 1
--  OUTPUT:     x K_VAR [record size 8 x:int@0 y:int@4] uses 1
--  OUTPUT:    level 1 main size 4
--  OUTPUT:     max K_VAR [bool size 4] uses 1
--  OUTPUT:     r K_VAR [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 1
--  OUTPUT:     x K_VAR [int size 4] uses 1
--  OUTPUT:     y K_VAR [int size 4] uses 1
--  OUTPUT:    level 0 global size 7
--  OUTPUT:     bool K_TYPE [bool size 4] uses 0
--  OUTPUT:     int K_TYPE [int size 4] uses 0
--  OUTPUT:     main K_PROC uses 1
--  OUTPUT:     max K_CONST = 100 uses 0
--  OUTPUT:     origin K_VAR [record size 8 x:int@0 y:int@4] uses 1
--  OUTPUT:     point K_TYPE [record size 8 x:int@0 y:int@4] uses 0
--  OUTPUT:     rect K_TYPE [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 0
--  OUTPUT: > }
--  OUTPUT: leave block1 with 2 symbols
--  OUTPUT: > var tmp int
--  OUTPUT: > var tmp2 int
--  OUTPUT: > var a int
--  OUTPUT: > undef tmp
--  OUTPUT:   removed tmp
--  OUTPUT: > undef y
--  OUTPUT:   removed y
--  OUTPUT: > undef nope
--  OUTPUT:   line 28: error: nope not declared in this scope
--  OUTPUT: > use x
--  OUTPUT:   x -> level 1: x K_VAR [int size 4]
--  OUTPUT: > var q quux
--  OUTPUT:   line 30: error: quux is not a type
--  OUTPUT: > type pair record a:int a:int
--  OUTPUT:   line 31: error: field a repeated
--  OUTPUT: > dump
--  OUTPUT:   scopes:
--  OUTPUT:    level 1 main size 5
--  OUTPUT:     a K_VAR [int size 4] uses 0
--  OUTPUT:     max K_VAR [bool size 4] uses 1
--  OUTPUT:     r K_VAR [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 1
--  OUTPUT:     tmp2 K_VAR [int size 4] uses 0
--  OUTPUT:     x K_VAR [int size 4] uses 2
--  OUTPUT:    level 0 global size 7
--  OUTPUT:     bool K_TYPE [bool size 4] uses 0
--  OUTPUT:     int K_TYPE [int size 4] uses 0
--  OUTPUT:     main K_PROC uses 1
--  OUTPUT:     max K_CONST = 100 uses 0
--  OUTPUT:     origin K_VAR [record size 8 x:int@0 y:int@4] uses 1
--  OUTPUT:     point K_TYPE [record size 8 x:int@0 y:int@4] uses 0
--  OUTPUT:     rect K_TYPE [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 0
--  OUTPUT: > }
--  OUTPUT:   warning: a declared at line 25 is never used
--  OUTPUT:   warning: tmp2 declared at line 24 is never used
--  OUTPUT: leave main with 5 symbols
--  OUTPUT: > use max
--  OUTPUT:   max -> level 0: max K_CONST = 100
--  OUTPUT: > }
--  OUTPUT: leave global with 7 symbols
--  OUTPUT: > }
--  OUTPUT:   line 36: error: no scope to leave
--  OUTPUT: warnings: 2
--  OUTPUT: table empty: TRUE
--  OUTPUT: restored snapshot, level 1
--  OUTPUT:   scopes:
--  OUTPUT:    level 1 main size 4
--  OUTPUT:     max K_VAR [bool size 4] uses 1
--  OUTPUT:     r K_VAR [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 1
--  OUTPUT:     x K_VAR [int size 4] uses 1
--  OUTPUT:     y K_VAR [int size 4] uses 1
--  OUTPUT:    level 0 global size 7
--  OUTPUT:     bool K_TYPE [bool size 4] uses 0
--  OUTPUT:     int K_TYPE [int size 4] uses 0
--  OUTPUT:     main K_PROC uses 0
--  OUTPUT:     max K_CONST = 100 uses 0
--  OUTPUT:     origin K_VAR [record size 8 x:int@0 y:int@4] uses 1
--  OUTPUT:     point K_TYPE [record size 8 x:int@0 y:int@4] uses 0
--  OUTPUT:     rect K_TYPE [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 0
--  OUTPUT:   z -> level 1: z K_VAR [record size 8 x:int@0 y:int@4]
--  OUTPUT:   x -> level 1: x K_VAR [int size 4]
--  OUTPUT: leave main with 5 symbols
--  OUTPUT:   line 104: error: x is not declared
--  OUTPUT:   warning: max declared at line 5 is never used
--  OUTPUT: leave global with 7 symbols
--  OUTPUT:   line 106: error: no scope to leave
--  OUTPUT: done, table empty: TRUE

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: > { global
--  OUTPUT: enter global (level 0)
--  OUTPUT: > type int
--  OUTPUT: > type bool
--  OUTPUT: > type int int
--  OUTPUT:   line 4: error: int already declared at line 2
--  OUTPUT: > const max 100
--  OUTPUT: > type point record x:int y:int
--  OUTPUT: > type rect record lo:point hi:point c:bool
--  OUTPUT: > var origin point
--  OUTPUT: > proc main
--  OUTPUT: > { main
--  OUTPUT: enter main (level 1)
--  OUTPUT: > var x int
--  OUTPUT: > var y int
--  OUTPUT: > var max bool
--  OUTPUT:   note: max shadows level 0
--  OUTPUT: > var r rect
--  OUTPUT: > use x y max r origin
--  OUTPUT:   x -> level 1: x K_VAR [int size 4]
--  OUTPUT:   y -> level 1: y K_VAR [int size 4]
--  OUTPUT:   max -> level 1: max K_VAR [bool size 4]
--  OUTPUT:   r -> level 1: r K_VAR [record size 20 lo:point@0 hi:point@8 c:bool@16]
--  OUTPUT:   origin -> level 0: origin K_VAR [record size 8 x:int@0 y:int@4]
--  OUTPUT: > use zz
--  OUTPUT:   line 16: error: zz is not declared
--  OUTPUT: (snapshot taken, depth 1)
--  OUTPUT: > { block1
--  OUTPUT: enter block1 (level 2)
--  OUTPUT: > var x point
--  OUTPUT:   note: x shadows level 1
--  OUTPUT: > const k 7
--  OUTPUT: > use x k main
--  OUTPUT:   x -> level 2: x K_VAR [record size 8 x:int@0 y:int@4]
--  OUTPUT:   k -> level 2: k K_CONST = 7
--  OUTPUT:   main -> level 0: main K_PROC
--  OUTPUT: > dump
--  OUTPUT:   scopes:
--  OUTPUT:    level 2 block1 size 2
--  OUTPUT:     k K_CONST = 7 uses 1
--  OUTPUT:     x K_VAR [record size 8 x:int@0 y:int@4] uses 1
--  OUTPUT:    level 1 main size 4
--  OUTPUT:     max K_VAR [bool size 4] uses 1
--  OUTPUT:     r K_VAR [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 1
--  OUTPUT:     x K_VAR [int size 4] uses 1
--  OUTPUT:     y K_VAR [int size 4] uses 1
--  OUTPUT:    level 0 global size 7
--  OUTPUT:     bool K_TYPE [bool size 4] uses 0
--  OUTPUT:     int K_TYPE [int size 4] uses 0
--  OUTPUT:     main K_PROC uses 1
--  OUTPUT:     max K_CONST = 100 uses 0
--  OUTPUT:     origin K_VAR [record size 8 x:int@0 y:int@4] uses 1
--  OUTPUT:     point K_TYPE [record size 8 x:int@0 y:int@4] uses 0
--  OUTPUT:     rect K_TYPE [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 0
--  OUTPUT: > }
--  OUTPUT: leave block1 with 2 symbols
--  OUTPUT: > var tmp int
--  OUTPUT: > var tmp2 int
--  OUTPUT: > var a int
--  OUTPUT: > undef tmp
--  OUTPUT:   removed tmp
--  OUTPUT: > undef y
--  OUTPUT:   removed y
--  OUTPUT: > undef nope
--  OUTPUT:   line 28: error: nope not declared in this scope
--  OUTPUT: > use x
--  OUTPUT:   x -> level 1: x K_VAR [int size 4]
--  OUTPUT: > var q quux
--  OUTPUT:   line 30: error: quux is not a type
--  OUTPUT: > type pair record a:int a:int
--  OUTPUT:   line 31: error: field a repeated
--  OUTPUT: > dump
--  OUTPUT:   scopes:
--  OUTPUT:    level 1 main size 5
--  OUTPUT:     a K_VAR [int size 4] uses 0
--  OUTPUT:     max K_VAR [bool size 4] uses 1
--  OUTPUT:     r K_VAR [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 1
--  OUTPUT:     tmp2 K_VAR [int size 4] uses 0
--  OUTPUT:     x K_VAR [int size 4] uses 2
--  OUTPUT:    level 0 global size 7
--  OUTPUT:     bool K_TYPE [bool size 4] uses 0
--  OUTPUT:     int K_TYPE [int size 4] uses 0
--  OUTPUT:     main K_PROC uses 1
--  OUTPUT:     max K_CONST = 100 uses 0
--  OUTPUT:     origin K_VAR [record size 8 x:int@0 y:int@4] uses 1
--  OUTPUT:     point K_TYPE [record size 8 x:int@0 y:int@4] uses 0
--  OUTPUT:     rect K_TYPE [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 0
--  OUTPUT: > }
--  OUTPUT:   warning: a declared at line 25 is never used
--  OUTPUT:   warning: tmp2 declared at line 24 is never used
--  OUTPUT: leave main with 5 symbols
--  OUTPUT: > use max
--  OUTPUT:   max -> level 0: max K_CONST = 100
--  OUTPUT: > }
--  OUTPUT: leave global with 7 symbols
--  OUTPUT: > }
--  OUTPUT:   line 36: error: no scope to leave
--  OUTPUT: warnings: 2
--  OUTPUT: table empty: TRUE
--  OUTPUT: restored snapshot, level 1
--  OUTPUT:   scopes:
--  OUTPUT:    level 1 main size 4
--  OUTPUT:     max K_VAR [bool size 4] uses 1
--  OUTPUT:     r K_VAR [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 1
--  OUTPUT:     x K_VAR [int size 4] uses 1
--  OUTPUT:     y K_VAR [int size 4] uses 1
--  OUTPUT:    level 0 global size 7
--  OUTPUT:     bool K_TYPE [bool size 4] uses 0
--  OUTPUT:     int K_TYPE [int size 4] uses 0
--  OUTPUT:     main K_PROC uses 0
--  OUTPUT:     max K_CONST = 100 uses 0
--  OUTPUT:     origin K_VAR [record size 8 x:int@0 y:int@4] uses 1
--  OUTPUT:     point K_TYPE [record size 8 x:int@0 y:int@4] uses 0
--  OUTPUT:     rect K_TYPE [record size 20 lo:point@0 hi:point@8 c:bool@16] uses 0
--  OUTPUT:   z -> level 1: z K_VAR [record size 8 x:int@0 y:int@4]
--  OUTPUT:   x -> level 1: x K_VAR [int size 4]
--  OUTPUT: leave main with 5 symbols
--  OUTPUT:   line 104: error: x is not declared
--  OUTPUT:   warning: max declared at line 5 is never used
--  OUTPUT: leave global with 7 symbols
--  OUTPUT:   line 106: error: no scope to leave
--  OUTPUT: done, table empty: TRUE
