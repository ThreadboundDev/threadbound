namespace ThreadboundWorkspace;

internal sealed record DayBrief(DateOnly Day, IReadOnlyList<Activity> Yesterday, IReadOnlyList<string> Suggestions, Activity? MostRecent);

internal static class DailyBrief
{
    public static DayBrief Create(Milestone milestone, Func<string, TaskPlan> loadPlan,
        IEnumerable<Activity> activity, DateTimeOffset now, TimeZoneInfo zone)
    {
        var day = DateOnly.FromDateTime(TimeZoneInfo.ConvertTime(now, zone).DateTime);
        var ordered = activity.Where(entry => entry.At <= now).OrderByDescending(entry => entry.At).ToArray();
        var yesterday = ordered.Where(entry =>
            DateOnly.FromDateTime(TimeZoneInfo.ConvertTime(entry.At, zone).DateTime) == day.AddDays(-1)).Take(8).ToArray();
        var open = milestone.Checkpoints.Where(item => !item.Complete)
            .Select(item => (Item: item, Plan: loadPlan(item.Id))).ToArray();
        var suggestions = new List<string>();

        var waiting = open.FirstOrDefault(item => item.Plan.Status == "Ready for review");
        if (waiting.Item is not null)
            suggestions.Add($"Review {waiting.Item.Id} · {waiting.Item.Title}.");
        var next = open.FirstOrDefault(item => item.Plan.Status is "In progress" or "Planned");
        if (next.Item is not null)
            suggestions.Add($"Continue {next.Item.Id} · {(next.Plan.Goal.Length > 0 ? next.Plan.Goal : next.Item.Title)}.");
        var blocked = open.FirstOrDefault(item => item.Plan.Status == "Blocked");
        if (blocked.Item is not null)
            suggestions.Add($"Unblock {blocked.Item.Id} · {blocked.Item.Title}.");
        var accepted = open.FirstOrDefault(item => item.Plan.Status == "Accepted");
        if (accepted.Item is not null)
            suggestions.Add($"Review the evidence and update the worklist for {accepted.Item.Id}.");
        return new DayBrief(day, yesterday, suggestions.Take(3).ToArray(), ordered.FirstOrDefault());
    }
}
