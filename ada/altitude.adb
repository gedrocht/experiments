--  An aircraft climbs until it breaks a limit, and Ada catches it.
--  Shows the safety features that keep Ada in aircraft and trains: types with
--  a range, units that can't be mixed by accident, and checked promises.
with Ada.Text_IO;    use Ada.Text_IO;
with Ada.Assertions;

procedure Altitude is

   --  Feet and Metres are different types, so adding one to the other does
   --  not compile.
   type Feet   is range 0 .. 40_000;
   type Metres is range 0 .. 12_192;

   function To_Metres (Height : Feet) return Metres is
     (Metres (Float (Height) * 0.3048));

   --  "Pre" is a promise that the caller must keep.
   procedure Climb (Height : in out Feet; By : Feet)
     with Pre => By <= 15_000
   is
   begin
      Height := Height + By;
      --  Feet'Image is the number as text, with a space in front.
      Put_Line ("Climbed to" & Feet'Image (Height) & " ft ="
                & Metres'Image (To_Metres (Height)) & " m");
   end Climb;

   Height : Feet := 10_000;

begin
   Climb (Height, By => 12_000);
   Climb (Height, By => 15_000);

   begin
      Climb (Height, By => 5_000);
   exception
      when Constraint_Error =>
         Put_Line ("Refused: 5000 ft more would pass"
                   & Feet'Image (Feet'Last) & " ft");
   end;

   begin
      Climb (Height, By => 20_000);
   exception
      when Ada.Assertions.Assertion_Error =>
         Put_Line ("Refused: 20000 ft is too much for one climb");
   end;

   Put_Line ("Still safe at" & Feet'Image (Height) & " ft");
end Altitude;
