--  Non-interference corpus (review6/corpus/src/c23_symtab.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Symbol table for a toy compiler: a stack of scopes (optional list of
--  scope records), each holding an Indefinite_Hashed_Map from names to
--  symbol records that contain optionals (type descriptors with optional
--  sub-descriptors). Lookups walk the scope chain with a cursor; scopes
--  are popped with X := X.Outer; symbol types are rewritten in place via
--  Update_Element; a Doubly_Linked_List of records with optionals logs
--  diagnostics.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Hash;
with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Containers.Doubly_Linked_Lists;

procedure Opt_Corpus_C23_Symtab is

   type Type_Kind is (T_Int, T_Bool, T_Array, T_Pointer);

   type Type_Desc is record
      Kind    : Type_Kind;
      Length  : Natural := 0;
      Element : null or Type_Desc;
   end record;

   type Symbol is record
      Level : Natural;
      Typ   : null or Type_Desc;
      Uses  : Natural := 0;
   end record;

   package Sym_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type => String, Element_Type => Symbol, Hash => Ada.Strings.Hash,
      Equivalent_Keys => "=");

   type Scope is record
      Depth   : Natural;
      Symbols : Sym_Maps.Map;
      Outer   : null or Scope;
   end record;

   type Diag is record
      Line : Positive;
      Name : null or Type_Desc;
   end record;
   package Diag_Lists is new Ada.Containers.Doubly_Linked_Lists (Diag);

   Env   : null or Scope;
   Diags : Diag_Lists.List;

   function Image (T : null or Type_Desc) return String is
     (if T = null then "?"
      else (case T.Kind is
               when T_Int => "int",
               when T_Bool => "bool",
               when T_Array => "array[" & T.Length'Image & "] of "
                               & Image (T.Element),
               when T_Pointer => "ptr to " & Image (T.Element)));

   procedure Open_Scope is
   begin
      Env := Scope'(Depth => (if Env = null then 0 else Env.Depth + 1),
                    Symbols => Sym_Maps.Empty_Map, Outer => Env);
   end Open_Scope;

   procedure Close_Scope is
   begin
      Env := Env.Outer;
   end Close_Scope;

   procedure Declare_Sym (Name : String; T : Type_Desc) is
   begin
      Env.Symbols.Include (Name, Symbol'(Level => Env.Depth, Typ => T,
                                         Uses => 0));
   end Declare_Sym;

   function Lookup (Name : String; Line : Positive) return String is
      Cur : null or Scope := Env;
   begin
      while Cur /= null loop
         if Cur.Symbols.Contains (Name) then
            return Name & "@" & Cur.Symbols (Name).Level'Image & ": "
              & Image (Cur.Symbols (Name).Typ);
         end if;
         Cur := Cur.Outer;
      end loop;
      Diags.Append (Diag'(Line => Line, Name => null));
      return Name & ": undeclared";
   end Lookup;

   procedure Use_Sym (Name : String) is
      procedure Inc (K : String; S : in out Symbol) is
      begin
         S.Uses := S.Uses + 1;
         if S.Typ.Kind = T_Pointer and then S.Uses > 1 then
            --  decay: pointer used twice becomes array of its target
            S.Typ := Type_Desc'(Kind => T_Array, Length => S.Uses,
                                Element => S.Typ.Element);
         end if;
      end Inc;
   begin
      if Env.Symbols.Contains (Name) then
         Env.Symbols.Update_Element (Env.Symbols.Find (Name), Inc'Access);
      end if;
   end Use_Sym;

   Int_T  : constant Type_Desc := (Kind => T_Int, others => <>);
   Bool_T : constant Type_Desc := (Kind => T_Bool, others => <>);
begin
   Open_Scope;
   Declare_Sym ("x", Int_T);
   Declare_Sym ("flags", (T_Array, 8, Bool_T));
   Open_Scope;
   Declare_Sym ("x", (T_Pointer, 0, (T_Array, 3, Int_T)));
   Declare_Sym ("y", Bool_T);
   Put_Line (Lookup ("x", 10));
   Put_Line (Lookup ("flags", 11));
   Put_Line (Lookup ("z", 12));
   Use_Sym ("x");
   Use_Sym ("x");
   Put_Line (Lookup ("x", 13));
   Open_Scope;
   Declare_Sym ("m", (T_Array, 2, (T_Array, 2, Int_T)));
   Env.Outer.Symbols.Include ("y", Symbol'(Level => 99, Typ => null, Uses => 0));
   Put_Line (Lookup ("m", 20));
   Put_Line (Lookup ("y", 21));
   Close_Scope;
   Close_Scope;
   Put_Line (Lookup ("x", 30));
   Put_Line (Lookup ("y", 31));
   for D of Diags loop
      D.Name := Int_T;
   end loop;
   Diags.Append (Diag'(Line => 40, Name => (T_Pointer, 0, Bool_T)));
   for D of reverse Diags loop
      Put_Line ("diag line" & D.Line'Image & " " & Image (D.Name));
   end loop;
   Close_Scope;
   Put_Line ("empty: " & Boolean'Image (Env = null));
end Opt_Corpus_C23_Symtab;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: x@ 1: ptr to array[ 3] of int
--  OUTPUT: flags@ 0: array[ 8] of bool
--  OUTPUT: z: undeclared
--  OUTPUT: x@ 1: array[ 2] of array[ 3] of int
--  OUTPUT: m@ 2: array[ 2] of array[ 2] of int
--  OUTPUT: y@ 99: ?
--  OUTPUT: x@ 0: int
--  OUTPUT: y: undeclared
--  OUTPUT: diag line 40 ptr to bool
--  OUTPUT: diag line 31 int
--  OUTPUT: diag line 12 int
--  OUTPUT: empty: TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: x@ 1: ptr to array[ 3] of int
--  OUTPUT: flags@ 0: array[ 8] of bool
--  OUTPUT: z: undeclared
--  OUTPUT: x@ 1: array[ 2] of array[ 3] of int
--  OUTPUT: m@ 2: array[ 2] of array[ 2] of int
--  OUTPUT: y@ 99: ?
--  OUTPUT: x@ 0: int
--  OUTPUT: y: undeclared
--  OUTPUT: diag line 40 ptr to bool
--  OUTPUT: diag line 31 int
--  OUTPUT: diag line 12 int
--  OUTPUT: empty: TRUE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: x@ 1: ptr to array[ 3] of int
--  OUTPUT: flags@ 0: array[ 8] of bool
--  OUTPUT: z: undeclared
--  OUTPUT: x@ 1: array[ 2] of array[ 3] of int
--  OUTPUT: m@ 2: array[ 2] of array[ 2] of int
--  OUTPUT: y@ 99: ?
--  OUTPUT: x@ 0: int
--  OUTPUT: y: undeclared
--  OUTPUT: diag line 40 ptr to bool
--  OUTPUT: diag line 31 int
--  OUTPUT: diag line 12 int
--  OUTPUT: empty: TRUE

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: x@ 1: ptr to array[ 3] of int
--  OUTPUT: flags@ 0: array[ 8] of bool
--  OUTPUT: z: undeclared
--  OUTPUT: x@ 1: array[ 2] of array[ 3] of int
--  OUTPUT: m@ 2: array[ 2] of array[ 2] of int
--  OUTPUT: y@ 99: ?
--  OUTPUT: x@ 0: int
--  OUTPUT: y: undeclared
--  OUTPUT: diag line 40 ptr to bool
--  OUTPUT: diag line 31 int
--  OUTPUT: diag line 12 int
--  OUTPUT: empty: TRUE
