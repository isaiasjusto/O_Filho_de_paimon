using UnrealBuildTool;

public class OFilhoDePaimonTarget : TargetRules
{
    public OFilhoDePaimonTarget(TargetInfo target) : base(target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("OFilhoDePaimon");
    }
}
