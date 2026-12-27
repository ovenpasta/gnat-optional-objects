--  Optional objects in class-wide aspects that remain legal: a parameter null
--  or T that is no controlling one, a default null, an explicit conversion, and
--  a postcondition that is not inherited by an overriding subprogram.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: T
--  OUTPUT: F
--  OUTPUT: T
--  OUTPUT: F
--  OUTPUT: ok

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Class_Wide_Aspect is
   package P is
      type T is tagged private with Type_Invariant'Class => Okt (T);
      function Okt (X : T; Y : null or T := null) return Boolean;
      function Okc (X : null or T) return Boolean;

      procedure Pre (X : in out T; Y : null or T) with
        Pre'Class  => Okt (X, Y) and then Y = null and then not Okc (Y),
        Post'Class => Okc (P.T (X));
      procedure Post (X : in out T) with
        Post'Class => Okc (X);
      procedure Spec (X : in out T) with
        Pre  => Okc (X),
        Post => Okc (X);
   private
      type T is tagged record
         A : Integer := 1;
      end record;
      function Okt (X : T; Y : null or T := null) return Boolean is
        (X.A > 0 and then Y = null);
      function Okc (X : null or T) return Boolean is
        (X /= null and then X.A > 0);
   end P;

   package body P is
      procedure Pre (X : in out T; Y : null or T) is
      begin
         Put_Line ("T");
      end Pre;
      procedure Post (X : in out T) is null;
      procedure Spec (X : in out T) is null;
   end P;

   package Q is
      type F is new P.T with record
         B : Integer := 1;
      end record;
      overriding procedure Pre (X : in out F; Y : null or P.T);
   end Q;

   package body Q is
      procedure Pre (X : in out F; Y : null or P.T) is
      begin
         Put_Line ("F");
      end Pre;
   end Q;

   procedure Call (X : in out P.T'Class) is
   begin
      X.Pre (null);
      X.Post;
      X.Spec;
   end Call;

   X : P.T;
   Y : Q.F;
begin
   P.Pre (X, null);
   Q.Pre (Y, null);
   Call (X);
   Call (Y);
   Put_Line ("ok");
end Opt_Class_Wide_Aspect;
