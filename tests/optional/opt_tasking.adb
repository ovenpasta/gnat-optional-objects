--  Null inclusion in entry declarations, accept statements, entry bodies
--  and entry families

procedure Opt_Tasking is
   type T is record
      A : Integer;
   end record;

   task TT is
      entry E (P : null or T);
      entry EF (1 .. 2) (P : in null or T);
   end TT;

   task body TT is
   begin
      accept E (P : null or T) do
         null;
      end E;
      accept EF (1) (P : in null or T);
   end TT;

   protected PO is
      entry E (P : null or T);
      function F return null or T;
   private
      C : null or T;
   end PO;

   protected body PO is
      entry E (P : null or T) when True is
      begin
         null;
      end E;

      function F return null or T is (C);
   end PO;
begin
   null;
end Opt_Tasking;

--  Each position parses with -gnatX0; the tree printer shows NULL OR
--  TEST: compile -gnats -gnatX0 -gnatdo
--  EXPECT: entry e (p : null or t);
--  EXPECT: entry ef (1 .. 2) (p : in null or t);
--  EXPECT: accept e (p : null or t) do
--  EXPECT: accept ef (1) (p : in null or t);
--  EXPECT: function f return null or t;
--  EXPECT: c : null or t;
--  EXPECT: entry e (p : null or t) when true is
--  EXPECT: function f return null or t is
--  NOT-EXPECT: error

--  Without -gnatX0 each position is rejected as an extension
--  TEST: error
--  EXPECT: opt_tasking.adb:10:20: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_tasking.adb:11:33: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_tasking.adb:16:21: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_tasking.adb:19:29: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_tasking.adb:23:20: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_tasking.adb:24:25: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_tasking.adb:26:11: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_tasking.adb:30:20: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_tasking.adb:35:25: error: null inclusion is a GNAT-specific extension
--  ERRORS: 18

--  With -gnatX0 (step 2.4), "null or T" denotes the optional wrapper of T in
--  entries, accept statements, entry bodies and protected subprograms; the
--  component of the protected type is still rejected
--  TEST: error -gnatX0
--  EXPECT: opt_tasking.adb:26:19: error: null inclusion is not yet supported for components of protected types
--  ERRORS: 1

--  -gnatG prints the wrapper type in the profiles
--  TEST: error -gnatX0 -gnatG
--  EXPECT: entry e (p : tNI);
--  EXPECT: entry ef (1 .. 2) (p : in tNI);
--  EXPECT: function f return tNI;
--  EXPECT: entry e (p : tNI) when true is
--  EXPECT: c : null or t;
--  ERRORS: 1
