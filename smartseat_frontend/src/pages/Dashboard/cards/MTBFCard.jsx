import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import { Activity, TrendingUp } from "lucide-react";

export default function MTBFCard({ hours = 847, improvement = 12.3 }) {
  return (
    <Card className="rounded-2xl  from-card to-primary-950/10">
      <CardHeader>
        <CardTitle className="text-base flex items-center gap-2">
          <Activity className="h-4 w-4 text-primary-600" />
          Mean Time Between Failures (MTBF)
        </CardTitle>
      </CardHeader>

      <CardContent>
        <div className="flex items-center justify-between">
          <div>
            <p className="text-foreground">{hours} hours</p>
            <p className="text-xs text-muted-foreground mt-1">
              Fleet-wide average
            </p>
          </div>

          {/* <div className="flex items-center gap-2">
            <TrendingUp className="h-5 w-5 text-green-600" />
            <div className="text-right">
              <p className="text-green-600">+{improvement}%</p>
              <p className="text-xs text-muted-foreground">vs last month</p>
            </div>
          </div> */}
        </div>
      </CardContent>
    </Card>
  );
}
