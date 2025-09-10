namespace RogueUtils.Data
{
	public interface IValueMonitor<T>
	{
		void MonitoredValueChanged(T value, T oldValue);
	}
}
