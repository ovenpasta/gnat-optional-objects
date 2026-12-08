with Ada.Text_IO;
package body T12_P is
   overriding procedure Adjust (O : in out C) is
   begin
      if O.Kill then
         O.Kill := False;
         R.Interfere;   --  another task releases a block the copy still reads
      end if;
   end Adjust;

   task body R is
   begin
      loop
         select
            accept Interfere do
               begin
                  if Mode = 'a' then
                     X.K (70).Sub := null;        --  explicit release
                  else
                     X.K (70) := (Sub => null);   --  assignment of the owner
                  end if;
                  Ada.Text_IO.Put_Line ("R: released (WRONG)");
               exception
                  when Program_Error =>
                     Ada.Text_IO.Put_Line ("R: Program_Error");
               end;
            end Interfere;
         or
            terminate;
         end select;
      end loop;
   end R;
end T12_P;
