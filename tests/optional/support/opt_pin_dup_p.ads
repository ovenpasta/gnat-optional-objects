--  Support of opt_pin_actual_copies.adb: subprograms with checks after the
--  call on their in out or out parameters (predicates, invariants, range
--  checks of the copy back, postconditions with 'Old, contract cases) that
--  release X.

package Opt_Pin_Dup_P is
   type Interval is record
      Lo, Hi : Integer;
   end record
     with Dynamic_Predicate => Interval.Lo <= Interval.Hi;

   type Counter is private
     with Type_Invariant => Valid (Counter);
   function Valid (C : Counter) return Boolean;
   procedure Bump (C : in out Counter);

   subtype Small is Integer range 0 .. 100;
   subtype Even is Integer with Dynamic_Predicate => Even mod 2 = 0;

   type Node is record
      Span : Interval := (1, 2);
      Cnt  : Counter;
      S    : Small := 1;
      E    : Even := 2;
      F    : Integer := 1;
      Next : null or Node;
   end record;

   X : null or Node;

   procedure Widen (I : in out Interval);
   procedure Set (V : out Small);
   procedure Twice (V : in out Even);
   procedure Inc (V : in out Integer)
     with Post => V = V'Old + 1;
   procedure Inc_Cases (V : in out Integer)
     with Contract_Cases => (V > 0 => V = V'Old + 1, others => V = V'Old);
private
   type Counter is record
      N : Natural := 0;
   end record;
end Opt_Pin_Dup_P;
