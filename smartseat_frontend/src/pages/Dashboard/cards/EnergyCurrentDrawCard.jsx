import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import {
  ResponsiveContainer,
  LineChart,
  Line
} from "recharts";
import { Zap } from "lucide-react";

export default function EnergyCurrentDrawCard({ data }) {
  return (
    <Card className="rounded-2xl">
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <Zap className="h-4 w-4 text-blue-600" />
          Avg Current Draw (A)
        </CardTitle>
      </CardHeader>

      <CardContent>
        <ResponsiveContainer width="100%" height={120}>
          <LineChart data={data}>
            <Line
              type="monotone"
              dataKey="current"
              stroke="#3b82f6"
              strokeWidth={2}
              dot={false}
            />
          </LineChart>
        </ResponsiveContainer>

        <div className="mt-2 text-center">
          <p className="text-foreground">8.3A</p>
          <p className="text-xs text-muted-foreground">Per active seat</p>
        </div>
      </CardContent>
    </Card>
  );
}
