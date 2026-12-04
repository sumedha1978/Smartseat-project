import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import { Badge } from "../../../components/ui/badge";
import { Progress } from "../../../components/ui/progress";
import { cn } from "../../../components/ui/utils";

export default function MaintenanceItemCard({ item }) {
  if (!item) {
    return (
      <Card className="rounded-2xl border border-gray-200">
        <CardContent className="p-4">
          <p className="text-muted-foreground">Loading...</p>
        </CardContent>
      </Card>
    );
  }

  // ✅ derive values for UI
  const count = item.count || 0;

  // health % (for summary cards)
  const health =
    item.type === "critical"
      ? 100
      : item.type === "warning"
      ? 70
      : 30;

  // fake service days (you can improve later)
  const dueIn =
    item.type === "critical"
      ? 1
      : item.type === "warning"
      ? 7
      : 30;

  const status =
    item.type === "critical"
      ? "warning"
      : item.type === "warning"
      ? "warning"
      : "good";

  return (
   <Card
  className={cn(
    "cursor-pointer rounded-2xl border border-gray-200 hover:shadow-md transition-all duration-200",
    "w-full min-w-[200px] max-w-[240px]"
  )}
>
      <CardHeader className="pb-3">
        <div className="flex items-center justify-between">
          <CardTitle className="text-sm">{item.name}</CardTitle>

          <Badge
            variant="outline"
            className={cn(
              status === "warning" && "border-orange-600 text-orange-600",
              status === "good" && "border-green-600 text-green-600"
            )}
          >
            {status === "warning" ? "Monitor" : "Good"}
          </Badge>
        </div>
      </CardHeader>

      <CardContent>
        <div className="flex items-end justify-between mb-2">
          <div>
            <p className="text-foreground text-lg font-semibold">
              {count.toLocaleString()}
            </p>
            <p className="text-xs text-muted-foreground">Components</p>
          </div>

          {/* <div className="text-right">
            <p className="text-xs text-muted-foreground">Service in</p>
            <p
              className={cn(
                status === "warning" ? "text-orange-600" : "text-green-600"
              )}
            >
              ~{dueIn} days
            </p>
          </div> */}
        </div>

        <Progress 
          value={health} 
          className={cn(
            "h-2 mb-2",
            item.type === "critical" && "bg-red-100 dark:bg-red-900/20 [&>[data-slot=progress-indicator]]:bg-red-500 dark:[&>[data-slot=progress-indicator]]:bg-red-400",
            item.type === "warning" && "bg-orange-100 dark:bg-orange-900/20 [&>[data-slot=progress-indicator]]:bg-orange-500 dark:[&>[data-slot=progress-indicator]]:bg-orange-400",
            item.type === "normal" && "bg-green-100 dark:bg-green-900/20 [&>[data-slot=progress-indicator]]:bg-green-500 dark:[&>[data-slot=progress-indicator]]:bg-green-400"
          )} 
        />

        {/* <p className="text-xs text-muted-foreground">
          {health}% utilization
        </p> */}
      </CardContent>
    </Card>
  );
}