--  An instance in the spec of a generic unit, which is compiled alone

with Opt_Gl_G;

generic
package Opt_Gl_Wrap is
   package I is new Opt_Gl_G;
end Opt_Gl_Wrap;
