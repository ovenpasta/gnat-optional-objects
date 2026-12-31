--  In a class-wide aspect, the current instance or a controlling formal is of
--  the type of any descendant: it cannot be passed for a parameter null or T.
--  The error is reported on the aspect.

--  TEST: error -gnatX0 -gnata
--  EXPECT: reject.adb:16:66: error: value of type "T" cannot be converted
--  EXPECT: reject.adb:30:40: error: value of type "T" cannot be converted
--  EXPECT: reject.adb:32:41: error: value of type "T" cannot be converted
--  EXPECT: it is of a descendant type when the aspect is inherited
--  EXPECT: it is of a descendant type in the aspect inherited by "Post"
--  NOT-EXPECT: error: expected type
--  NOT-EXPECT: error: found type

procedure Opt_Class_Wide_Aspect_Reject is
   package P is
      type T is tagged private with Type_Invariant'Class => Okc (T);
      function Okc (X : null or T) return Boolean;
      type F is new T with private;
   private
      type T is tagged record A : Integer := 1; end record;
      function Okc (X : null or T) return Boolean is (X.A > 0);
      type F is new T with record B : Integer := 1; end record;
   end P;

   package Q is
      type T is tagged record A : Integer := 1; end record;
      function Okc (X : null or T) return Boolean is (X.A > 0);

      procedure Pre (X : in out T) with
        Pre'Class              => Okc (X);
      procedure Post (X : in out T) with
        Post'Class              => Okc (X);
   end Q;

   package body Q is
      procedure Pre (X : in out T) is null;
      procedure Post (X : in out T) is null;
   end Q;

   package R is
      type F is new Q.T with null record;
      overriding procedure Post (X : in out F);
   end R;

   package body R is
      procedure Post (X : in out F) is null;
   end R;

begin
   null;
end Opt_Class_Wide_Aspect_Reject;
