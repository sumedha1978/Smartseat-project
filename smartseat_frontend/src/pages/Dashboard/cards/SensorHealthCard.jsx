import { Card, CardContent, CardHeader, CardTitle } from "../../../components/ui/card";
import { Cpu } from "lucide-react";
import { ResponsiveContainer, RadialBarChart, RadialBar } from "recharts";

export default function SensorHealthCard({ value = 96.8, onClick }) {
  const chartData = [{ value, fill: "#14b8a6" }];

  return (
    <Card 
      onClick={onClick}
      className="cursor-pointer rounded-2xl border-2 hover:shadow-lg transition-all duration-200"
    >
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <Cpu className="h-4 w-4 text-primary-600" />
          Sensor Health Index
        </CardTitle>
      </CardHeader>

      <CardContent className="flex flex-col items-center justify-center">
        <ResponsiveContainer width="100%" height={120}>
          <RadialBarChart
            cx="50%"
            cy="50%"
            innerRadius="60%"
            outerRadius="90%"
            data={chartData}
            startAngle={180}
            endAngle={0}
          >
            <RadialBar dataKey="value" cornerRadius={10} />
          </RadialBarChart>
        </ResponsiveContainer>

        <div className="text-center -mt-4">
          <p className="text-foreground">{value}%</p>
          <p className="text-xs text-muted-foreground">All sensors operational</p>
        </div>
      </CardContent>
    </Card>
  );
}
