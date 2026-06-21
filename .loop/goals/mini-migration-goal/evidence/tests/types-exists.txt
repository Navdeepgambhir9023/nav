// Shared TypeScript types for the mini-migration.
// In a real migration these would be .d.ts files consumed by every component.
// For this dogfood we keep them as .ts so they're directly inspectable.

export interface ButtonProps {
  label: string;
  onClick: (e: any) => void;
  disabled?: boolean;
}

export interface FormProps {
  onSubmit: (value: string) => void;
  initialValue?: string;
}

export interface VNode {
  type: string;
  props: Record<string, any> | null;
  children: any[];
}
