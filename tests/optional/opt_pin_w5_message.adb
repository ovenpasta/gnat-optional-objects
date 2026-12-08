--  Rule W5 (review6/s/c03.adb, item 13): an optional object, or an object
--  with optional parts, that is a component depending on a discriminant of
--  a mutable object cannot be an actual; the message says why and what to
--  do instead. A part of the value of such a component (through the
--  dereference, pinned during the call) is accepted, as is a component
--  without optional parts.

procedure Opt_Pin_W5_Message is
   type Node is record
      V : Integer := 0;
   end record;
   type Ints is array (1 .. 2) of Integer;
   type Expr (Kind : Natural := 0) is record
      case Kind is
         when 0 => Lit : Integer := 0;
         when 1 => L, R : null or Node;
         when others => I : Ints;
      end case;
   end record;
   function Val (N : null or Node) return Integer is
     (if N = null then 0 else N.V);
   function Val2 (N : Node) return Integer is (N.V);
   function SumI (A : Ints) return Integer is (A (1));
   E : Expr;
   C : Expr (1);
   X : Integer;
begin
   X := Val (E.L);          --  rejected
   X := Val2 (E.L);         --  accepted (a part of the value, pinned)
   X := SumI (E.I);         --  accepted (no optional part)
   X := Val (C.L);          --  accepted (constrained object)
   declare
      L : constant null or Node := E.L;
   begin
      X := Val (L);         --  accepted (a copy)
   end;
end Opt_Pin_W5_Message;

--  TEST: error -gnatX0
--  ERRORS: 3
--  EXPECT: opt_pin_w5_message.adb:28:15: error: actual for "N" is a component depending on a discriminant of a mutable object, with optional parts
--  EXPECT: opt_pin_w5_message.adb:28:15: error: the call could change the discriminant while the formal exists, overwriting the component (and releasing its optional parts)
--  EXPECT: opt_pin_w5_message.adb:28:15: error: declare the object with a discriminant constraint, or pass a copy of the component
