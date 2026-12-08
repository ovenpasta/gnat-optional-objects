--  NOT NULL and NULL OR cannot both be given

package Opt_Conflict is
   type T is record
      A : Integer;
   end record;

   X1 : not null null or T;
   X2 : null or not null T;
   X3 : constant not null null or T := (A => 1);
   subtype S1 is not null null or T;
   subtype S2 is null or not null T;
   type R is record
      C1 : not null null or T;
      C2 : null or not null T;
   end record;
   procedure P1 (X : in not null null or T);
   procedure P2 (X : null or not null T);
   function F1 return not null null or T;
   function F2 return null or not null T;
end Opt_Conflict;

--  TEST: error -gnatX0
--  EXPECT: opt_conflict.ads:8:09: error: "not null" and "null or" cannot both be given
--  EXPECT: opt_conflict.ads:9:09: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_conflict.ads:10:18: error: "not null" and "null or" cannot both be given
--  EXPECT: opt_conflict.ads:11:18: error: "not null" and "null or" cannot both be given
--  EXPECT: opt_conflict.ads:12:18: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_conflict.ads:14:12: error: "not null" and "null or" cannot both be given
--  EXPECT: opt_conflict.ads:15:12: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_conflict.ads:17:25: error: "not null" and "null or" cannot both be given
--  EXPECT: opt_conflict.ads:18:22: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_conflict.ads:19:23: error: "not null" and "null or" cannot both be given
--  EXPECT: opt_conflict.ads:20:23: error: "null or" and "not null" cannot both be given
--  ERRORS: 11

--  Without -gnatX0 the conflict is still reported
--  TEST: error
--  EXPECT: opt_conflict.ads:8:09: error: "not null" and "null or" cannot both be given
--  EXPECT: opt_conflict.ads:9:09: error: null inclusion is a GNAT-specific extension
