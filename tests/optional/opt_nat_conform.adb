--  Step 2.4: a subprogram body must have the same null inclusions as its
--  declaration (the optional wrapper being a distinct type, a body that
--  differs only by null inclusions would otherwise declare another
--  subprogram, so the declaration also misses its body); the same holds for
--  'Access of a subprogram.

procedure Opt_Nat_Conform is
   package P is
      type T is record
         A : Integer;
         N : null or T;
      end record;

      procedure P1 (X : null or T);
      procedure P2 (X : T);
      function F1 return null or T;
      function F2 return T;
      procedure P3 (X : in out null or T; Y : Integer);
      procedure P4 (X : null or T);

      type AP is access procedure (X : null or T);
   end P;

   package body P is
      procedure P1 (X : T) is null;                      --  ERROR
      procedure P2 (X : null or T) is null;              --  ERROR
      function F1 return T is (A => 1, N => null);       --  ERROR
      function F2 return null or T is (null);            --  ERROR
      procedure P3 (X : in out T; Y : Integer) is null;  --  ERROR
      procedure P4 (X : null or T) is null;              --  OK

      procedure R (X : T) is null;
      A : AP := R'Access;                                --  ERROR
   end P;
begin
   null;
end Opt_Nat_Conform;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_conform.adb:14:17: error: missing body for "P1"
--  EXPECT: opt_nat_conform.adb:15:17: error: missing body for "P2"
--  EXPECT: opt_nat_conform.adb:16:16: error: missing body for "F1"
--  EXPECT: opt_nat_conform.adb:17:16: error: missing body for "F2"
--  EXPECT: opt_nat_conform.adb:18:17: error: missing body for "P3"
--  EXPECT: opt_nat_conform.adb:25:17: error: not fully conformant with declaration at line 14
--  EXPECT: opt_nat_conform.adb:25:17: error: null inclusion for "X" does not match
--  EXPECT: opt_nat_conform.adb:26:17: error: not fully conformant with declaration at line 15
--  EXPECT: opt_nat_conform.adb:26:17: error: null inclusion for "X" does not match
--  EXPECT: opt_nat_conform.adb:27:16: error: not fully conformant with declaration at line 16
--  EXPECT: opt_nat_conform.adb:27:16: error: null inclusion of result does not match
--  EXPECT: opt_nat_conform.adb:28:16: error: not fully conformant with declaration at line 17
--  EXPECT: opt_nat_conform.adb:28:16: error: null inclusion of result does not match
--  EXPECT: opt_nat_conform.adb:29:17: error: not fully conformant with declaration at line 18
--  EXPECT: opt_nat_conform.adb:29:17: error: null inclusion for "X" does not match
--  EXPECT: opt_nat_conform.adb:33:18: error: expected type "AP" defined at line 21
--  EXPECT: opt_nat_conform.adb:33:18: error: found type access to procedure "R" defined at line 33
--  NOT-EXPECT: opt_nat_conform.adb:30:
--  NOT-EXPECT: _p
--  NOT-EXPECT: NI"
--  ERRORS: 17
