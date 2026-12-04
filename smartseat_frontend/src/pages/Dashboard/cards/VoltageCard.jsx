import { Card, CardHeader, CardTitle, CardContent } from "../../../components/ui/card";
import { Battery } from "lucide-react";
import { Badge } from "../../../components/ui/badge";
import { PieChart, Pie, Cell } from "recharts";

export default function VoltageCard({ voltage = 12.9 }) {
  const percent = Math.min((voltage / 14) * 100, 100);

  const pieData = [
    { name: "used", value: percent },
    { name: "remaining", value: 100 - percent },
  ];

  const COLORS = {
    used: "#14b8a6",
    remaining: "#e2e8f0"
  };

  return (
   <Card className="cursor-pointer rounded-2xl border-2 border-gray-200 hover:shadow-lg">
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <Battery className="h-4 w-4 text-primary-600" />
          Power Supply Voltage
        </CardTitle>
      </CardHeader>

      <CardContent className="flex flex-col items-center justify-center">

        <div className="relative flex items-center justify-center">
          <PieChart width={130} height={130}>
            <Pie
              data={pieData}
              cx="50%"
              cy="50%"
              innerRadius={42}
              outerRadius={55}
              paddingAngle={2}
              dataKey="value"
              startAngle={90}
              endAngle={450}
              animationDuration={900}
            >
              <Cell key="used" fill={COLORS.used} />
              <Cell key="remaining" fill={COLORS.remaining} />
            </Pie>
          </PieChart>

          {/* centered text */}
          <div className="absolute flex flex-col items-center justify-center">
            <p className="text-[8px] font-semibold">{voltage}V</p>
            <p className="text-[8px] text-muted-foreground">12–14V</p>
          </div>
        </div>

        <Badge
          className={`mt-2 ${
            voltage < 12.0
              ? "bg-red-600"
              : voltage < 12.4
              ? "bg-yellow-500"
              : "bg-green-600"
          }`}
        >
          {voltage < 12.0
            ? "Low"
            : voltage < 12.4
            ? "Warning"
            : "Normal"}
        </Badge>
      </CardContent>
    </Card>
  );
}
