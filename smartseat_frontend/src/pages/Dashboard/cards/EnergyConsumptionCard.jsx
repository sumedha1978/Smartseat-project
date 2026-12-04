import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import { Battery } from "lucide-react";
import { PieChart, Pie, Cell } from "recharts";

export default function EnergyConsumptionCard({ value = 1667, max = 2000 }) {
  const percentage = ((value / max) * 100).toFixed(0);

  const pieData = [
    { name: "Used", value },
    { name: "Remaining", value: max - value },
  ];

  const COLORS = ["#14b8a6", "#e2e8f0"];

  return (
    <Card className="rounded-2xl">
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <Battery className="h-4 w-4 text-green-600" />
          Energy Consumption (Wh)
        </CardTitle>
      </CardHeader>

      <CardContent className="flex flex-col items-center justify-center py-2">

        {/* ⭐ Wrap both chart and text inside a relative container */}
        <div className="relative w-32 h-32 flex items-center justify-center">

          {/* Pie Gauge */}
          <PieChart width={130} height={130}>
            <Pie
              data={pieData}
              cx="50%"
              cy="50%"
              innerRadius={42}
              outerRadius={56}
              startAngle={90}
              endAngle={-270}
              paddingAngle={3}
              dataKey="value"
              stroke="none"
            >
              {pieData.map((_, i) => (
                <Cell key={i} fill={COLORS[i]} />
              ))}
            </Pie>
          </PieChart>

          {/* ⭐ Centered Text (now visible and moveable) */}
          <div className="absolute inset-0 flex flex-col items-center justify-center z-10 -translate-y-1">
            <p className="text-lg font-semibold">{percentage}%</p>
            <p className="text-xs text-muted-foreground">Used</p>
          </div>

        </div>

        {/* Value */}
        <p className="text-foreground mt-2">{value.toLocaleString()} Wh</p>
        <p className="text-xs text-muted-foreground">Today</p>
      </CardContent>
    </Card>
  );
}
