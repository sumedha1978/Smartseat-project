import MiniKpiCard from "./MiniKpiCard";
import { CheckCircle2, ThermometerSun, Gauge, Star } from "lucide-react";

export default function MiniKpiGrid() {
  return (
    <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">

      <MiniKpiCard
        title="Temp Deviation"
        value="±0.3°C"
        icon={CheckCircle2}
        color="to-primary-950/10"
      />

      <MiniKpiCard
        title="Avg Runtime/Trip"
        value="48 min"
        icon={ThermometerSun}
        color="to-blue-950/10"
      />

      <MiniKpiCard
        title="Control Accuracy"
        value="98.7%"
        icon={Gauge}
        color="to-green-950/10"
      />

      <MiniKpiCard
        title="User Satisfaction"
        value="4.6 / 5.0"
        icon={Star}
        color="to-purple-950/10"
      />

    </div>
  );
}
