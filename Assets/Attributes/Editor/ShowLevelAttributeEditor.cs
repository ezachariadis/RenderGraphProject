using Golems.Attributes;

namespace Golems
{
    public partial class AttributesEditor
    {
        /// <summary>
        /// Show the ShowLevelAttributes
        /// </summary>
        private void OnInspectorGUIShowLevelAttribute()
        {
            ShowLevelAttribute.EditorShowLevelInfo(target, "<color=green>Level info</color>");
        }
    }
}