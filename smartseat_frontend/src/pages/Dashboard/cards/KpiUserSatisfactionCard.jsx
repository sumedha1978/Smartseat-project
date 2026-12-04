import MiniKpiCard from "./MiniKpiCard";
import { Star } from "lucide-react";

export default function KpiUserSatisfactionCard() {
  return (
    <MiniKpiCard
      title="User Satisfaction"
      value="4.6 / 5.0"
      icon={Star}
      iconColorClass="text-yellow-500"
      bg="purple-950"
    />
  );
}
