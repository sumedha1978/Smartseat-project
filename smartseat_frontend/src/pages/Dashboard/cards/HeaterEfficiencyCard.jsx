import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import { ThermometerSun, TrendingUp } from "lucide-react";

export default function HeaterEfficiencyCard({ efficiency = 0.42, improvement = 5.2 }) {
  return (
    <Card className="rounded-2xl border border-gray-200  hover:shadow-lg cursor-pointer transition-all duration-200">
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <ThermometerSun className="h-4 w-4 text-green-600" />
          Heater Efficiency Index
        </CardTitle>
      </CardHeader>

      <CardContent className="flex flex-col items-center justify-center py-8">
        <div className="flex items-end gap-2">
          <p className="text-foreground">{efficiency}</p>
          <span className="text-xs text-muted-foreground mb-1">°C/W</span>
        </div>

        <div className="flex items-center gap-1 mt-2">
          <TrendingUp className="h-3 w-3 text-green-600" />
          <p className="text-xs text-green-600">+{improvement}% efficiency</p>
        </div>
      </CardContent>
    </Card>
  );
}
