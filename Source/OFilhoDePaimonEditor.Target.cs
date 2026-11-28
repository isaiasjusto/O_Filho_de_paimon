using UnrealBuildTool;

public class OFilhoDePaimonEditorTarget : TargetRules
{
    public OFilhoDePaimonEditorTarget(TargetInfo target) : base(target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("OFilhoDePaimon");
    }
}
