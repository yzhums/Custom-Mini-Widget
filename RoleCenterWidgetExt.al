pageextension 50193 "Role Center Widget Ext" extends "Business Manager Role Center"
{
    layout
    {
        addfirst(RoleCenter)
        {
            part(MiniWidgetPart; "Mini Widget CardPart")
            {
                ApplicationArea = All;
            }
        }
    }
}