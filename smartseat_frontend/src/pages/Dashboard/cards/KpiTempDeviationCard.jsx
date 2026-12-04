import MiniKpiCard from "./MiniKpiCard";
import { CheckCircle2 } from "lucide-react";

export default function KpiTempDeviationCard() {
  return (
    <MiniKpiCard
      title="Temp Deviation"
      value="±0.3°C"
      icon={CheckCircle2}
      iconColorClass="text-green-600"
      bg="primary-950"
    />
  );
}
