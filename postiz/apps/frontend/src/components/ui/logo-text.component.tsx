import React from 'react';

export const LogoTextComponent = () => {
  return (
    <div className="inline-flex items-center gap-2.5" aria-label="Media.Slax">
      <img
        src="/media-slax/mark.png"
        alt=""
        aria-hidden="true"
        className="h-8 w-8 object-contain"
      />
      <span className="text-[22px] font-semibold leading-none tracking-tight text-current">
        Media<span className="text-[#A78BFA]">.Slax</span>
      </span>
    </div>
  );
};
