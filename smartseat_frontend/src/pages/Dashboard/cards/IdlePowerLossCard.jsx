import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import {
  ResponsiveContainer,
  BarChart,
  Bar
} from "recharts";
import { Activity } from "lucide-react";

export default function IdlePowerLossCard({ data }) {
  return (
    <Card className="rounded-2xl">
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <Activity className="h-4 w-4 text-yellow-600" />
          Idle Power Loss (W)
        </CardTitle>
      </CardHeader>

      <CardContent>
        <ResponsiveContainer width="100%" height={120}>
          <BarChart data={data}>
            <Bar dataKey="power" fill="#eab308" radius={[4, 4, 0, 0]} />
          </BarChart>
        </ResponsiveContainer>

        <div className="mt-2 text-center">
          <p className="text-foreground">0.8W</p>
          <p className="text-xs text-muted-foreground">Average standby</p>
        </div>
      </CardContent>
    </Card>
  );
}
