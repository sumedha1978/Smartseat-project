import { Activity } from "lucide-react";
import QuickNavCard from "./QuickNavCard";

export default function SystemHealthNavCard({ onClick }) {
  return (
    <QuickNavCard
      icon={Activity}
      label="System Health"
      subtitle="Summary"
      bg="blue-600"
      onClick={onClick}
    />
  );
}
