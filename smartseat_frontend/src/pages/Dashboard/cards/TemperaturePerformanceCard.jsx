import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import {
  ResponsiveContainer,
  AreaChart,
  Area,
  XAxis,
  YAxis,
  Tooltip,
  CartesianGrid,
  Legend,
  Line
} from "recharts";

export default function TemperaturePerformanceCard({ data }) {
  return (
    <Card className="rounded-2xl">
      <CardHeader>
        <CardTitle className="text-base">Temperature Control Performance</CardTitle>
        <p className="text-xs text-muted-foreground">Set vs Actual temperature (°C)</p>
      </CardHeader>

      <CardContent>
        <ResponsiveContainer width="100%" height={280}>
          <AreaChart data={data}>
            <defs>
              <linearGradient id="tempGradient" x1="0" y1="0" x2="0" y2="1">
                <stop offset="5%" stopColor="#f97316" stopOpacity={0.3} />
                <stop offset="95%" stopColor="#f97316" stopOpacity={0} />
              </linearGradient>
            </defs>

            <CartesianGrid strokeDasharray="3 3" className="stroke-muted" />

            <XAxis dataKey="time" className="text-xs" />
            <YAxis className="text-xs" domain={[20, 25]} />

            <Tooltip
              contentStyle={{
                backgroundColor: "var(--color-card)",
                border: "1px solid var(--color-border)",
                borderRadius: "12px"
              }}
            />

            <Legend />

            <Line
              type="monotone"
              dataKey="set"
              stroke="#14b8a6"
              strokeWidth={2}
              strokeDasharray="5 5"
              name="Set Temp"
            />

            <Area
              type="monotone"
              dataKey="actual"
              stroke="#f97316"
              fill="url(#tempGradient)"
              strokeWidth={2}
              name="Actual Temp"
            />
          </AreaChart>
        </ResponsiveContainer>
      </CardContent>
    </Card>
  );
}
