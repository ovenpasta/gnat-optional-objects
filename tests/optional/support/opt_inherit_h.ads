with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
package Opt_Inherit_H is
   type Rec is record
      K : Integer := 1;
      S : Unbounded_String;
   end record;
   subtype OR1 is null or Rec;
   function Mk (K : Integer) return Rec;
   procedure Show (X : null or Rec);
   procedure Inc (X : in out null or Rec; By : Integer := 1);
   procedure Set (X : out null or Rec; K : Integer);
   function Get (K : Integer) return null or Rec;
   function Next (X : null or Rec) return null or Rec;
   function Bump (X : in out null or Rec) return null or Rec;
   procedure Def (X : null or Rec := null; Y : null or Rec := Mk (5);
   Z : Rec := Mk (7));
   procedure Two (X, Y : in out null or Rec);
   procedure Acc (X : access OR1);
   function "+" (L, R : null or Rec) return null or Rec;
   type Arr is array (Positive range <>) of Integer;
   procedure Show (X : null or Arr);
   procedure Set (X : in out null or Arr; K : Integer);
   function Get (K : Integer) return null or Arr;
   procedure Mix (X : Arr; Y : in out null or Arr);
   type Priv is private;
   function Mk (K : Integer) return Priv;
   function Val (X : Priv) return Integer;
   procedure Show (X : null or Priv);
   procedure Set (X : in out null or Priv; K : Integer);
   function Get (K : Integer) return null or Priv;
   type Priv2 is private;
   procedure Show (X : null or Priv2);
   procedure Set (X : in out null or Priv2; K : Integer);
   function Get (K : Integer) return null or Priv2;
private
   type Priv is array (1 .. 2) of Integer;
   type Priv2 is record S : Unbounded_String; end record;
end Opt_Inherit_H;
