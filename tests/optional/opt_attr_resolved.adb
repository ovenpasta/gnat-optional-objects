--  Attributes that the compiler resolves during their analysis, whatever the
--  context expects, as values of optional objects: the implicit conversion to
--  null or T must still take place. Each result is compared with the value of
--  the same attribute in a constant of type T, which is not optional.

--  TEST: run -gnatX0
--  VALGRIND-ACCESS
--  OUTPUT: String done
--  OUTPUT: Bit_Order done
--  OUTPUT: Tagged done
--  OUTPUT: Generic done
--  OUTPUT: Overloading: string string
--  OUTPUT: Operators: TRUE TRUE FALSE
--  TEST: run -gnatX0 -O2
--  VALGRIND-ACCESS
--  OUTPUT: String done
--  OUTPUT: Bit_Order done
--  OUTPUT: Tagged done
--  OUTPUT: Generic done
--  OUTPUT: Overloading: string string
--  OUTPUT: Operators: TRUE TRUE FALSE

with Ada.Text_IO; use Ada.Text_IO;
with System;      use System;

procedure Opt_Attr_Resolved is
   type Rec is record
      A, B : Integer := 0;
   end record;

   type Root is tagged record
      N : Integer := 3;
   end record;

   type Child is new Root with record
      M : Integer := 9;
   end record;

   Obj : Child := (N => 7, M => 8);

   --  Boxed wrapper of an unconstrained array type

   procedure Test_String is
      V : constant String := Standard'Compiler_Version;
      T : constant String := Standard'Target_Name;
      K : constant String := Rec'Type_Key;

      subtype O is null or String;

      procedure Check (Where : String; X : O; Expected : String) is
      begin
         if X = null then
            Put_Line ("null: " & Where);
         elsif String'(X) /= Expected then
            Put_Line ("wrong value: " & Where);
         end if;
      end Check;

      procedure Default (X : O := Standard'Compiler_Version) is
      begin
         Check ("default", X, V);
      end Default;

      function Expr return O is (Standard'Compiler_Version);

      function Ret (B : Boolean) return O is
      begin
         if B then
            return Standard'Target_Name;
         end if;

         return X : O := Rec'Type_Key;
      end Ret;

      type Holder is record
         I : Integer := 1;
         C : O := Standard'Compiler_Version;
      end record;

      type List is array (1 .. 3) of O;
      type Acc is access O;

      X : O := Standard'Compiler_Version;
      C : constant O := Rec'Type_Key;
      H : Holder;
      G : Holder := (I => 2, C => Standard'Target_Name);
      L : constant List := (Standard'Target_Name, null, Rec'Type_Key);
      P : Acc;
      F : constant Boolean := G.I = 2;
   begin
      Check ("object", X, V);
      Check ("constant", C, K);
      X := Standard'Target_Name;
      Check ("assignment", X, T);
      Check ("actual", Standard'Compiler_Version, V);
      Default;
      Check ("expression function", Expr, V);
      Check ("return", Ret (True), T);
      Check ("extended return", Ret (False), K);
      Check ("component default", H.C, V);
      Check ("record aggregate", G.C, T);
      H.C := Rec'Type_Key;
      Check ("component", H.C, K);
      G := (@ with delta C => Standard'Compiler_Version);
      Check ("delta aggregate", G.C, V);
      Check ("array aggregate", L (1), T);
      Check ("array aggregate", L (3), K);

      if L (2) /= null then
         Put_Line ("not null");
      end if;

      Check ("qualified", O'(Standard'Target_Name), T);
      Check ("if", (if F then Standard'Target_Name else null), T);
      Check ("else", (if not F then null else Rec'Type_Key), K);
      X := (case G.I is when 2 => Standard'Compiler_Version,
                        when others => null);
      Check ("case", X, V);
      P := new O'(Standard'Target_Name);
      Check ("allocator", P.all, T);
      P.all := null;
      Put_Line ("String done");
   end Test_String;

   --  Inline wrapper of an enumeration type

   procedure Test_Bit_Order is
      V : constant Bit_Order := Rec'Bit_Order;
      W : constant Bit_Order := Rec'Scalar_Storage_Order;

      subtype O is null or Bit_Order;

      procedure Check (Where : String; X : O; Expected : Bit_Order := V) is
      begin
         if X = null then
            Put_Line ("null: " & Where);
         elsif X /= Expected then
            Put_Line ("wrong value: " & Where);
         end if;
      end Check;

      function Ret return O is (Rec'Bit_Order);

      type Holder is record
         C : O := Rec'Bit_Order;
      end record;

      type List is array (1 .. 2) of O;

      X : O := Rec'Bit_Order;
      H : Holder;
      L : constant List := (null, Rec'Scalar_Storage_Order);
   begin
      Check ("object", X);
      X := null;
      X := Rec'Scalar_Storage_Order;
      Check ("assignment", X, W);
      Check ("actual", Rec'Bit_Order);
      Check ("return", Ret);
      Check ("component default", H.C);
      Check ("array aggregate", L (2), W);
      Check ("qualified", O'(Rec'Bit_Order));
      Check ("conversion", O (Rec'Bit_Order));
      Check ("if", (if L (1) = null then Rec'Bit_Order else null));
      Put_Line ("Bit_Order done");
   end Test_Bit_Order;

   --  Boxed wrapper of a tagged type: 'Super is the view of the parent, whose
   --  copy has the tag of the parent type.

   procedure Test_Tagged is
      subtype O is null or Root;

      procedure Check (Where : String; X : O) is
      begin
         if X = null then
            Put_Line ("null: " & Where);
         elsif X.N /= 7 then
            Put_Line ("wrong value: " & Where);
         end if;
      end Check;

      function Ret return O is (Obj'Super);

      type List is array (1 .. 2) of O;

      X : O := Obj'Super;
      L : constant List := (others => Obj'Super);
   begin
      Check ("object", X);
      X := null;
      X := Obj'Super;
      Check ("assignment", X);
      Check ("actual", Obj'Super);
      Check ("return", Ret);
      Check ("array aggregate", L (2));
      Check ("if", (if X = null then null else Obj'Super));
      Put_Line ("Tagged done");
   end Test_Tagged;

   --  In an instance, which is analyzed again

   generic
      type E is private;
   package Gen is
      X : null or String := Standard'Compiler_Version;
      function F return null or String is (Standard'Target_Name);
      function B return null or Bit_Order is (Rec'Bit_Order);
   end Gen;

   procedure Test_Generic is
      package I is new Gen (Integer);
   begin
      if I.X = Standard'Compiler_Version
        and then I.F = Standard'Target_Name
        and then I.B = Rec'Bit_Order
      then
         Put_Line ("Generic done");
      end if;
   end Test_Generic;

   --  The type of the attribute takes part in overload resolution

   function Kind (X : null or Integer) return String is (" integer");
   function Kind (X : null or String) return String is (" string");

   Name : null or String;

begin
   Test_String;
   Test_Bit_Order;
   Test_Tagged;
   Test_Generic;
   Put_Line ("Overloading:" & Kind (Standard'Compiler_Version)
             & Kind (X => Rec'Type_Key));
   Name := Standard'Target_Name;
   Put ("Operators: ");
   Put (Boolean'Image (Name = Standard'Target_Name) & " ");
   Put (Boolean'Image (Standard'Target_Name = Name) & " ");
   Name := null;
   Put_Line (Boolean'Image (Name = Standard'Target_Name));
end Opt_Attr_Resolved;
