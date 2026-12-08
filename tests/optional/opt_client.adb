--  Generics instantiated in a client unit: null inclusions in the generic
--  unit, and the client's own null inclusions

with Opt_Gen;
with Opt_Gen2;

procedure Opt_Client is
   package I1 is new Opt_Gen (Integer);
   package I2 is new Opt_Gen (Boolean);
   package J is new Opt_Gen2 (Integer);

   X : null or J.T;
   procedure P (Y : null or J.T) is null;
begin
   null;
end Opt_Client;

--  Since phase 2.1, the object X of the client is supported (J.T is a record
--  type declared in an instance in the current unit), and since step 2.4
--  the parameter Y. Since null inclusions are supported in generic units,
--  so are the objects, parameters and results of Opt_Gen (null or T, T a
--  record type of the generic unit): each instance has its own wrapper.
--  TEST: compile -gnatX0
--  WITH: support/opt_gen.ads support/opt_gen.adb support/opt_gen2.ads
--  NOT-EXPECT: error

--  -gnatG prints the wrappers of each instance
--  TEST: compile -gnatX0 -gnatG
--  WITH: support/opt_gen.ads support/opt_gen.adb support/opt_gen2.ads
--  EXPECT: i1__x : opt_client__i1__tNI;
--  EXPECT: i2__x : opt_client__i2__tNI;
--  EXPECT: function opt_client__i1__f return opt_client__i1__tNI;

--  TEST: error
--  WITH: support/opt_gen.ads support/opt_gen.adb support/opt_gen2.ads
--  EXPECT: opt_client.adb:12:08: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_client.adb:13:21: error: null inclusion is a GNAT-specific extension
--  ERRORS: 4
