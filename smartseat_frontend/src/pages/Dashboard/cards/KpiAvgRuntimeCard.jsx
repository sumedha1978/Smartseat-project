import MiniKpiCard from "./MiniKpiCard";
import { ThermometerSun } from "lucide-react";

export default function KpiAvgRuntimeCard() {
  return (
    <MiniKpiCard
      title="Avg Runtime/Trip"
      value="48 min"
      icon={ThermometerSun}
      iconColorClass="text-blue-600"
      bg="blue-950"
    />
  );
}
