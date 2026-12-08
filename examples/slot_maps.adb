--  Body of the generic slot map: see slot_maps.ads for the design and the
--  friction list.

package body Slot_Maps is

   procedure Grow (M : in out Map);
   --  Replace the store by one twice as big, moving every payload

   procedure Check (M : Map; H : Handle);
   --  Raise Constraint_Error if H does not denote an element of M

   --------------
   -- Capacity --
   --------------

   function Capacity (M : Map) return Natural is
     (if M.Store = null then 0 else M.Store'Length);

   -----------
   -- Check --
   -----------

   procedure Check (M : Map; H : Handle) is
   begin
      if not Valid (M, H) then
         raise Constraint_Error with "stale handle " & Image (H);
      end if;
   end Check;

   -----------
   -- Length --
   -----------

   function Length (M : Map) return Natural is (M.Live);

   ---------
   -- Get --
   ---------

   function Get (M : Map; H : Handle) return Element is
   begin
      Check (M, H);
      return M.Store (H.Index).Payload;
   end Get;

   ----------
   -- Grow --
   ----------

   procedure Grow (M : in out Map) is
      Bigger : null or Slot_Array :=
        Slot_Array'(1 .. Natural'Max (4, 2 * Capacity (M)) => <>);
   begin
      for I in 1 .. M.Last loop
         Bigger (I).Generation := M.Store (I).Generation;
         Bigger (I).Next_Free  := M.Store (I).Next_Free;
         Bigger (I).Payload    := M.Store (I).Payload'Move;
      end loop;

      M.Store := Bigger'Move;
   end Grow;

   ------------
   -- Insert --
   ------------

   function Insert (M : in out Map; E : Element) return Handle is
      I : Positive;
   begin
      if M.Free_Head /= 0 then
         I := M.Free_Head;
         M.Free_Head := M.Store (I).Next_Free;
         M.Store (I).Next_Free := 0;
      else
         if M.Last = Capacity (M) then
            Grow (M);
         end if;

         M.Last := M.Last + 1;
         I := M.Last;
      end if;

      M.Store (I).Payload := E;
      M.Live := M.Live + 1;
      return (I, M.Store (I).Generation);
   end Insert;

   -------------
   -- Iterate --
   -------------

   procedure Iterate (M : Map) is
   begin
      for I in 1 .. M.Last loop
         if M.Store (I).Payload /= null then
            Process ((I, M.Store (I).Generation), M.Store (I).Payload);
         end if;
      end loop;
   end Iterate;

   ------------
   -- Remove --
   ------------

   procedure Remove (M : in out Map; H : Handle) is
   begin
      Check (M, H);
      M.Store (H.Index).Payload := null;
      M.Store (H.Index).Generation := M.Store (H.Index).Generation + 1;
      M.Store (H.Index).Next_Free := M.Free_Head;
      M.Free_Head := H.Index;
      M.Live := M.Live - 1;
   end Remove;

   -------------
   -- Replace --
   -------------

   procedure Replace (M : in out Map; H : Handle; E : Element) is
   begin
      Check (M, H);
      M.Store (H.Index).Payload := E;
   end Replace;

   ----------
   -- Take --
   ----------

   function Take (M : in out Map; H : Handle) return Element is
   begin
      Check (M, H);

      declare
         V : null or Element := M.Store (H.Index).Payload'Move;
      begin
         M.Store (H.Index).Generation := M.Store (H.Index).Generation + 1;
         M.Store (H.Index).Next_Free := M.Free_Head;
         M.Free_Head := H.Index;
         M.Live := M.Live - 1;
         return V;
      end;
   end Take;

   ------------
   -- Update --
   ------------

   procedure Update (M : in out Map; H : Handle) is
   begin
      Check (M, H);
      Process (M.Store (H.Index).Payload);
   end Update;

   -----------
   -- Valid --
   -----------

   function Valid (M : Map; H : Handle) return Boolean is
     (H.Index in 1 .. M.Last
      and then M.Store (H.Index).Generation = H.Generation
      and then M.Store (H.Index).Payload /= null);

end Slot_Maps;
